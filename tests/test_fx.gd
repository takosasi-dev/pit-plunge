# 演出と音とカメラのテスト: 揺れ 0 で穴のずれが全部のフレームで (0, 0)、光を切ったら光らせない(共通 §4)、
# 連鎖の確定だけ大きく出す(FR-5)、同じ音を同じフレームに重ねない、カメラはロボを上から 30% に置き下だけ先読みする(D-8)。
# fx には記録(data/replays/area1.json)で出た events を流す。写し元: knock-chain の tests/test_fx.gd(コミット 39fae28)。
extends "res://tests/suite.gd"

const B := preload("res://core/balance.gd")
const World := preload("res://core/world.gd")
const Replay := preload("res://core/replay.gd")
const Fx := preload("res://ui/fx.gd")
const Camera := preload("res://ui/camera.gd")
const Sfx := preload("res://audio/sfx.gd")


## 記録を流し、1 tick を 1 フレーム(約 8 ms)として fx に渡す。毎フレームのずれと光る物の数を返す。
static func feed(fx: Fx) -> Dictionary:
	var rec := Replay.load_replay("area1")
	var w := Replay.world_of(rec)
	var offsets: Array = []
	var lit := 0
	for inp: Dictionary in Replay.expand(rec["inputs"]):
		w.step(inp)
		var now := int(w.tick * 1000.0 / B.TICK_HZ)
		for e: Dictionary in w.events():
			fx.on_event(e, now)
		offsets.append(fx.offset(now))
		lit += fx.flash_ids(now).size() + (1 if fx.robot_lit(now) else 0)
	return {"offsets": offsets, "lit": lit}


func test_shake_zero_never_moves() -> bool:
	var fx := Fx.new()
	fx.shake_scale = float(B.SHAKE_LEVELS["0"])
	var r := feed(fx)
	ok(r["offsets"].size() > 500, "フレームが流れた")
	eq(r["offsets"].filter(func(o: Vector2) -> bool: return o != Vector2.ZERO).size(), 0, "揺れ 0 でずれたフレームの数")
	var full := feed(Fx.new())
	ok(full["offsets"].any(func(o: Vector2) -> bool: return o != Vector2.ZERO), "普通の揺れではずれる(テストが空振りしていない)")
	var half := Fx.new()
	half.shake_scale = float(B.SHAKE_LEVELS["half"])
	var max_full := 0.0
	var max_half := 0.0
	for o: Vector2 in full["offsets"]:
		max_full = maxf(max_full, o.length())
	for o: Vector2 in feed(half)["offsets"]:
		max_half = maxf(max_half, o.length())
	ok(max_half < max_full, "半分の揺れは普通より小さい")
	return true


func test_flash_off_never_lights() -> bool:
	var off := Fx.new()
	off.flash_on = false
	eq(feed(off)["lit"], 0, "光を切ったら光らせない")
	ok(feed(Fx.new())["lit"] > 0, "光を入れていれば光る")
	var h := Fx.new()
	h.flash_on = false
	h.on_event({"type": "hurt", "hp": 3}, 100)
	ok(not h.robot_lit(110), "光を切ったら被弾でもロボを光らせない")
	return true


func test_bank_popup_only_when_banked() -> bool:
	var fx := Fx.new()
	fx.on_combo_count(1, 100)
	fx.on_combo_count(2, 200)
	ok(fx.bump(210) > 1.0, "連鎖数が増えたら字が跳ねる")
	eq(fx.bump(200 + B.BUMP_MS + 1), 1.0, "跳ねは戻る")
	eq(fx.popup_t(300), -1.0, "連鎖の途中は大きく出さない(FR-5)")
	fx.on_event({"type": "combo_bank", "count": 1, "gems": 0}, 400)
	eq(fx.popup_t(401), -1.0, "1 連鎖の着地では大きく出さない")
	fx.on_event({"type": "combo_bank", "count": 3, "gems": 0}, 1000)
	ok(fx.popup_t(1001) >= 0.0, "確定の時に大きく出す")
	eq(fx.popup_t(1000 + B.POPUP_MS + 1), -1.0, "1 回だけで消える")
	fx.on_event({"type": "combo_lost", "count": 4}, 3000)
	eq(fx.popup_t(3001), -1.0, "失った時は出さない")
	return true


func test_downs_fade_out() -> bool:
	var fx := Fx.new()
	fx.on_event({"type": "stomp", "enemy": {"id": 3, "kind": "blob", "pos": [10.0, 20.0]}, "combo": 1}, 500)
	eq(fx.down_t(3, 500), 0.0, "倒れた直後")
	eq(fx.down_t(3, 500 + B.DOWN_FADE_MS), 1.0, "消えた")
	eq(fx.down_t(4, 500), -1.0, "倒れていない敵")
	eq(fx.downs[3]["how"], "stomp", "踏まれた")
	fx.on_event({"type": "stomp", "enemy": {"id": 5, "kind": "shell", "pos": [10.0, 20.0]}, "combo": 2, "flip": true}, 500)
	fx.on_event({"type": "bounce", "enemy": {"id": 6, "kind": "jelly", "pos": [10.0, 20.0]}}, 500)
	ok(not fx.downs.has(5) and not fx.downs.has(6), "ひっくり返った shell と跳ねた jelly は消さない")
	ok(5 in fx.flash_ids(500) and 6 in fx.flash_ids(500), "光らせはする")
	return true


func test_camera_places_robot_and_looks_down() -> bool:
	eq(Camera.target(1000.0, 0.0), 1000.0 - B.VIEW_H * B.CAMERA_TOP_RATIO, "止まっていればロボは上から 30%(D-8)")
	eq(Camera.target(1000.0, 400.0), 1000.0 - B.VIEW_H * B.CAMERA_TOP_RATIO + 400.0 * B.CAMERA_LOOK_MUL, "落ちる速さぶん下を多く見せる")
	for v: float in [B.MAX_FALL, B.DIVE_SPEED]:
		ok(1000.0 - Camera.target(1000.0, v) >= B.CAMERA_MIN_TOP, "速さ %d でもロボは画面の中(上から %d px 以上)" % [v, B.CAMERA_MIN_TOP])
	eq(Camera.target(1000.0, -600.0), Camera.target(1000.0, 0.0), "上向きの速さは使わない")
	eq(Camera.target(40.0, 0.0), 0.0, "穴の頭より上は見せない")
	var c := 0.0
	for i in 600:
		c = Camera.follow(c, 500.0, 1.0 / 60.0)
	ok(absf(c - 500.0) < 0.5, "なめらかに追いつく")
	ok(Camera.follow(0.0, 500.0, 1.0 / 60.0) < 200.0, "1 フレームでは飛ばない")
	return true


func test_sfx_same_sound_not_doubled_in_frame() -> bool:
	var s := Sfx.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(s)
	ok(s.play("stomp"), "鳴る")
	ok(not s.play("stomp"), "同じフレームの同じ音は鳴らさない")
	ok(s.play("smash", 3), "別の音は鳴る")
	ok(absf(s.last_pitch - pow(2.0, 3.0 / 12.0)) < 0.0001, "音程を半音で上げる")
	ok(not s.play("no_such_sound"), "知らない音は鳴らさず続ける")
	for n: String in Sfx.NAMES:
		ok(ResourceLoader.exists("res://assets/sfx/%s.wav" % n), "音 %s がある" % n)
	s.free()
	return true


func test_main_scene_script_loads() -> bool:
	for path: String in ["res://ui/main.gd", "res://ui/dive_view.gd"]:
		var script := load(path) as Script
		ok(script != null and script.can_instantiate(), "%s を読める(構文エラーが無い)" % path)
	return true
