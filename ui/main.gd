# Phase 2 の画面: 区域 1(固定の 3 区画 + 候補から種で選んだ区画)を落ちて遊ぶ。経った時間ぶん world.step() を回し(1 フレームの上限は balance)、
# snapshot を描き、events を演出と音に渡す。当たり・連鎖・体力は core だけが決める(INV-2)。起動引数 --shake=0|half|full・--no-flash。
# --smoke: 記録(core/replay.gd の SMOKE)を順に自動で遊び、どれも記録の expect のとおりで、描けていたら SMOKE_OK と終了コード 0。
extends Node2D

const B := preload("res://core/balance.gd")
const S := preload("res://core/strings.gd")
const World := preload("res://core/world.gd")
const Replay := preload("res://core/replay.gd")
const Sprites := preload("res://ui/sprites.gd")
const Actor := preload("res://ui/actor.gd")
const Kit := preload("res://ui/kit.gd")
const Fx := preload("res://ui/fx.gd")
const Camera := preload("res://ui/camera.gd")
const DeepView := preload("res://ui/deep_view.gd")
const Sfx := preload("res://audio/sfx.gd")
const Shapes := preload("res://ui/shapes.gd")

# キーボードとゲームパッドの初期の割り当て(§9.1)。[キー, ボタン, 軸, 軸の向き]。一時停止(Esc・Start)は Phase 3
const BINDINGS := {
	"move_left": [KEY_A, JOY_BUTTON_DPAD_LEFT, JOY_AXIS_LEFT_X, -1.0],
	"move_right": [KEY_D, JOY_BUTTON_DPAD_RIGHT, JOY_AXIS_LEFT_X, 1.0],
	"down": [KEY_S, JOY_BUTTON_DPAD_DOWN, JOY_AXIS_LEFT_Y, 1.0],
	"jump": [KEY_SPACE, JOY_BUTTON_A, -1, 0.0],
	"stomp": [KEY_J, JOY_BUTTON_X, -1, 0.0],
	"restart": [KEY_R, JOY_BUTTON_BACK, -1, 0.0],
}
const ENEMY_ANIM := {"blob": "walk", "urchin": "idle"}  # 敵の種類 → シートの動き

var world: World
var snap: Dictionary = {}
var fx := Fx.new()
var sfx: Sfx
var deep: DeepView
var view := Node2D.new()  # 穴の中(壁・敵・ロボ)。穴の座標で描き、カメラと揺れはこのノードの位置で出す
var hud := Node2D.new()  # 左右の帯と字(揺らさない)
var actor: Actor
var sheet: Dictionary = {}
var marks := {}  # 動き → 印のあるコマ
var enemy_sheets := {}  # 種類 → シート
var cam_y := 0.0
var _acc := 0.0
var _restart_ms := 0.0
var _wait_until := -1
# --smoke
var smoke := false
var _smoke_inputs: Array = []
var _smoke_pos := 0
var _smoke_run := -1  # Replay.SMOKE の何番目を流しているか
var _smoke_rec: Dictionary = {}
var _smoke_counts := {}
var _smoke_failed: Array = []
var _draws := 0  # 穴と帯を描いた回数(--smoke で描く所まで通ったかを見る)


static func register_inputs() -> void:
	for action: String in BINDINGS:
		if InputMap.has_action(action):
			continue
		var b: Array = BINDINGS[action]
		InputMap.add_action(action, 0.5)
		var key := InputEventKey.new()
		key.physical_keycode = b[0]
		InputMap.action_add_event(action, key)
		var pad := InputEventJoypadButton.new()
		pad.button_index = b[1]
		InputMap.action_add_event(action, pad)
		if int(b[2]) >= 0:
			var axis := InputEventJoypadMotion.new()
			axis.axis = b[2]
			axis.axis_value = b[3]
			InputMap.action_add_event(action, axis)


func _ready() -> void:
	register_inputs()
	var args := Array(OS.get_cmdline_user_args()) + Array(OS.get_cmdline_args())
	smoke = "--smoke" in args
	for a: String in args:
		if a.begins_with("--shake="):
			fx.shake_scale = float(B.SHAKE_LEVELS.get(a.trim_prefix("--shake="), 1.0))
		elif a == "--no-flash":
			fx.flash_on = false
	sfx = Sfx.new()
	add_child(sfx)
	deep = DeepView.new()
	add_child(deep)
	add_child(view)
	add_child(hud)
	view.draw.connect(_draw_view)
	hud.draw.connect(_draw_hud)
	sheet = Sprites.load_sheet("robot")
	if not sheet.is_empty():
		actor = Actor.new()
		view.add_child(actor)
		actor.setup(sheet, "roll")
		for anim: String in sheet["marks"]:
			var list: Array = sheet["marks"][anim]
			for i in list.size():
				if not list[i].is_empty():
					marks[anim] = i
	for kind: String in ENEMY_ANIM:
		enemy_sheets[kind] = Sprites.load_sheet(kind)
	if smoke:
		get_tree().create_timer(B.SMOKE_TIMEOUT_SECONDS).timeout.connect(_smoke_end.bind(false))
		_smoke_next()
		return
	# いつもの潜りは毎回違う種(FR-13。今日の潜りは Phase 3)
	world = World.new(int(Time.get_unix_time_from_system()))
	_restart()


func _restart() -> void:
	if world.state() != "error":
		world.restart_area()
	world.events()
	var f := Fx.new()
	f.shake_scale = fx.shake_scale
	f.flash_on = fx.flash_on
	fx = f
	_wait_until = -1
	snap = world.snapshot()
	if not snap["robot"].is_empty():
		cam_y = Camera.target(snap["robot"]["pos"][1], 0.0)


func _read_input() -> Dictionary:
	if smoke:
		var i: Dictionary = _smoke_inputs[_smoke_pos] if _smoke_pos < _smoke_inputs.size() else Replay.input_of("")
		_smoke_pos += 1
		return i
	var move := int(Input.is_action_pressed("move_right")) - int(Input.is_action_pressed("move_left"))
	return {"move": move, "down": Input.is_action_pressed("down"), "jump": Input.is_action_pressed("jump"),
		"stomp": Input.is_action_pressed("stomp")}


func _process(delta: float) -> void:
	var now := Time.get_ticks_msec()
	if world.state() == "playing":
		var steps := B.MAX_STEPS_PER_FRAME
		if not smoke:
			_acc += delta
			steps = int(_acc * B.TICK_HZ)
			if steps > B.MAX_STEPS_PER_FRAME:  # 長すぎるフレームは打ち切り、残りの時間は捨てる
				steps = B.MAX_STEPS_PER_FRAME
				_acc = 0.0
			else:
				_acc -= float(steps) / B.TICK_HZ
		for i in steps:
			world.step(_read_input())
			for e: Dictionary in world.events():
				_on_event(e, now)
			if world.state() != "playing":
				_wait_until = now + (B.CLEAR_WAIT_MS if world.state() == "cleared" else B.DOWN_WAIT_MS)
				if smoke:  # smoke は待たずに次へ(体力 0 は区域の頭へ戻すところまで通す)
					_wait_until = now
				break
		snap = world.snapshot()
		fx.on_combo_count(int(snap["combo"]["count"]), now)
	if smoke and world.state() == "playing" and _smoke_pos > _smoke_inputs.size():
		_smoke_finish_run()  # 記録の入力が尽きても止まらなかった
		return
	if _wait_until >= 0 and now >= _wait_until:
		if smoke:
			var end_state := world.state()
			_restart()
			if world.state() == "playing" and end_state == "down":
				_smoke_counts["restart"] = int(_smoke_counts.get("restart", 0)) + 1
			_smoke_finish_run(end_state)
			return
		_restart()
	# やり直し: 長押しで区域の頭へ(§9.1・§10)
	if not smoke and Input.is_action_pressed("restart"):
		_restart_ms += delta * 1000.0
		if _restart_ms >= B.RESTART_HOLD_MS:
			_restart_ms = -INF  # 離すまでもう一度は効かない
			_restart()
	elif not Input.is_action_pressed("restart"):
		_restart_ms = 0.0
	if not snap["robot"].is_empty():
		var goal := Camera.target(snap["robot"]["pos"][1], snap["robot"]["vel"][1])
		cam_y = goal if smoke else Camera.follow(cam_y, goal, delta)
	deep.set_depth(cam_y)
	view.position = Vector2(B.SHAFT_X, -cam_y) + fx.offset(now)
	_update_actor()
	view.queue_redraw()
	hud.queue_redraw()


func _on_event(e: Dictionary, now: int) -> void:
	fx.on_event(e, now)
	if smoke:
		Replay.count(_smoke_counts, e)
	match e["type"]:
		"jump":
			sfx.play("jump")
		"land":
			sfx.play("land")
		"stomp":  # 連鎖の数ごとに音程を上げる(FR-5)
			sfx.play("stomp", mini(int(e["combo"]) - 1, B.COMBO_PITCH_MAX))
		"dive_start":
			sfx.play("dive")
		"dive_kill":
			sfx.play("smash")
		"hurt":
			sfx.play("hurt")
		"combo_bank":
			if int(e["count"]) >= B.BANK_BIG_MIN:
				sfx.play("bank")
		"combo_lost":
			sfx.play("lost")
		"gem":
			sfx.play("gem")
		"break_floor":
			sfx.play("break")
		"bounce":
			sfx.play("boing")
		"shot":
			sfx.play("shot")


## core の動きの名前 → シートの [動き, コマ, 止めるか]。シートに無い動き(待機・落ちる・急降下・被弾)は近いコマで止める。
func _sheet_anim(anim: String) -> Array:
	var f: SpriteFrames = sheet["frames"]
	if f.has_animation(anim) and anim in ["idle", "roll", "dive", "hurt"]:
		return [anim, 0, false]
	match anim:
		"jump":  # 跳んだ時はもう宙にいるので、飛び出すコマから流す
			return ["jump", marks.get("jump", 0), false]
		"fall":
			return ["jump", f.get_frame_count("jump") - 1, true]
		"stomp":
			return ["stomp", marks.get("stomp", 0), false]
		"dive":
			return ["stomp", 0, true]
		"hurt":
			return ["stomp", 2, true]
	return ["roll", 0, true]


func _update_actor() -> void:
	if actor == null or snap["robot"].is_empty():
		return
	var r: Dictionary = snap["robot"]
	actor.position = Vector2(r["pos"][0], r["pos"][1])
	var a := _sheet_anim(r["anim"])
	actor.show_anim(a[0], int(r["facing"]), a[1], a[2])
	actor.speed_scale = 0.0 if int(snap["hitstop_left"]) > 0 else 1.0  # 止めの間は絵も止める
	actor.modulate.a = 0.4 if int(r["invuln"]) > 0 and (int(r["invuln"]) / 6) % 2 == 0 else 1.0


func _draw_view() -> void:
	_draws += 1
	if world.tiles == null:
		return
	var t := float(B.TILE_PX)
	var now := Time.get_ticks_msec()
	var r0 := maxi(floori(cam_y / t) - 1, 0)
	for r in range(r0, mini(r0 + int(B.VIEW_H / t) + 3, world.tiles.rows.size())):
		for c in B.CHUNK_COLS:
			var ch := world.tiles.cell(c, r)
			if ch == "#":
				view.draw_rect(Rect2(c * t, r * t, t, t), Kit.C_WALL)
				if world.tiles.cell(c, r - 1) != "#":
					view.draw_rect(Rect2(c * t, r * t, t, 4), Kit.C_WALL_TOP)
			elif ch != ".":
				Shapes.tile(view, ch, c * t, r * t, t)
	for g: Dictionary in snap["gems_near"]:
		Shapes.gem(view, Vector2(g["pos"][0], g["pos"][1]), g["ready"], now)
	var lit := fx.flash_ids(now)
	for e: Dictionary in snap["enemies_near"]:
		_draw_enemy(e["kind"], Vector2(e["pos"][0], e["pos"][1]), int(e["dir"]), 1.0, 1.0, int(e["id"]) in lit, e["flipped"], e["warn"])
	for s: Dictionary in snap["shots_near"]:
		Shapes.shot(view, Vector2(s["pos"][0], s["pos"][1]))
	for id: int in fx.downs:  # 倒れた敵: 踏まれた物はつぶれて、急降下で倒した物は広がって消える
		var d: Dictionary = fx.downs[id]
		var k := fx.down_t(id, now)
		if k >= 1.0:
			continue
		var sy := 1.0 - 0.75 * k if d["how"] == "stomp" else 1.0 + 0.6 * k
		_draw_enemy(d["kind"], Vector2(d["pos"][0], d["pos"][1]), -1, sy, 1.0 - k, id in lit)


## 敵の絵(Blender のシート assets/sprites/<種類>.png。シートの無い種類は ui/shapes.gd の形だけ)。pos は足元(箱の下の真ん中)。
## sy は縦の縮み(足元を中心)、a は不透明度。当たりは balance.gd の箱で、絵からは作らない(共通 §3)。左向きは左右を返す。
func _draw_enemy(kind: String, pos: Vector2, dir: int, sy: float, a: float, lit: bool, flipped := false, warn := false) -> void:
	var sh: Dictionary = enemy_sheets.get(kind, {})
	if sh.is_empty():
		Shapes.enemy(view, kind, pos, dir, flipped, warn, Time.get_ticks_msec(), sy, a)
	else:
		var anim: String = ENEMY_ANIM[kind]
		var f: SpriteFrames = sh["frames"]
		var i := int(Time.get_ticks_msec() * f.get_animation_speed(anim) / 1000.0) % f.get_frame_count(anim)
		var k: float = sh["scale"]
		view.draw_set_transform(pos, 0.0, Vector2(k * (-1.0 if dir < 0 else 1.0), k * sy))
		view.draw_texture(f.get_frame_texture(anim, i), -sh["pivots"][anim][i], Color(1, 1, 1, a))
		view.draw_set_transform(Vector2.ZERO)
	if lit:  # 白く光る 1 コマ(光を切ったら fx が空を返す)
		var s: Array = B.ENEMY_SIZE[kind]
		view.draw_circle(pos - Vector2(0, float(s[1]) * sy / 2), float(s[0]) * 0.62, Color(1, 1, 1, 0.9))


func _draw_hud() -> void:
	_draws += 1
	var font := ThemeDB.fallback_font
	var now := Time.get_ticks_msec()
	var right := B.SHAFT_X + B.SHAFT_W
	var band_r := B.VIEW_W - right
	hud.draw_rect(Rect2(0, 0, B.SHAFT_X, B.VIEW_H), Kit.color("band"))
	hud.draw_rect(Rect2(right, 0, band_r, B.VIEW_H), Kit.color("band"))
	if fx.robot_lit(now) and not snap["robot"].is_empty():  # 被弾で光るロボ(帯の上に出ないよう、穴の中だけ)
		var p := view.position + Vector2(snap["robot"]["pos"][0], snap["robot"]["pos"][1] - B.ROBOT_H / 2)
		hud.draw_circle(p, B.ROBOT_W * 0.6, Color(1, 1, 1, 0.85))
	hud.draw_string(font, Vector2(0, 52), S.TITLE, HORIZONTAL_ALIGNMENT_CENTER, B.SHAFT_X, 30, Kit.C_TEXT)
	hud.draw_string(font, Vector2(0, 80), S.SUBTITLE, HORIZONTAL_ALIGNMENT_CENTER, B.SHAFT_X, 14, Kit.C_DIM)
	if world.state() == "error":
		hud.draw_string(font, Vector2(B.SHAFT_X, 300), S.AREA_ERROR, HORIZONTAL_ALIGNMENT_CENTER, B.SHAFT_W, 24, Kit.C_TEXT)
		hud.draw_multiline_string(font, Vector2(B.SHAFT_X + 20, 340), "\n".join(world.errors), HORIZONTAL_ALIGNMENT_LEFT, B.SHAFT_W - 40, 14)
		return
	var r: Dictionary = snap["robot"]
	# 左の帯: 区域・深さ・体力・急降下(§9.4)
	var x := 48.0
	hud.draw_string(font, Vector2(x, 160), S.HUD_AREA % int(snap["area"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Kit.C_TEXT)
	hud.draw_string(font, Vector2(x, 220), S.HUD_DEPTH, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Kit.C_DIM)
	hud.draw_string(font, Vector2(x, 256), S.HUD_DEPTH_VALUE % int(float(snap["depth_px"]) / B.TILE_PX), HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Kit.C_TEXT)
	hud.draw_string(font, Vector2(x, 320), S.HUD_HP, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Kit.C_DIM)
	for i in B.PLAYER_HP:
		var on := i < int(r["hp"])
		hud.draw_circle(Vector2(x + 14 + i * 36, 346), 13.0, Kit.C_HP if on else Kit.C_LINE)
	hud.draw_string(font, Vector2(x, 410), S.HUD_DIVES, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Kit.C_DIM)
	for i in B.DIVE_MAX:  # 急降下の溜まり(FR-4): 下向きの三角
		var cx := x + 14 + i * 36
		var col := Kit.C_DIVE if i < int(r["dives"]) else Kit.C_LINE
		hud.draw_colored_polygon(PackedVector2Array([Vector2(cx - 13, 424), Vector2(cx + 13, 424), Vector2(cx, 450)]), col)
	# 右の帯: 連鎖(穴の脇。増えるたびに跳ねる)・確定の大きな表示(FR-5)
	var count: int = snap["combo"]["count"]
	hud.draw_string(font, Vector2(right + 48, 160), S.HUD_COMBO, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Kit.C_DIM)
	if count > 0:
		var size := int(56 * fx.bump(now))
		hud.draw_string_outline(font, Vector2(right + 48, 230), str(count), HORIZONTAL_ALIGNMENT_LEFT, -1, size, 8, Kit.C_LINE)
		hud.draw_string(font, Vector2(right + 48, 230), str(count), HORIZONTAL_ALIGNMENT_LEFT, -1, size, Kit.C_TEXT)
	hud.draw_string(font, Vector2(right + 48, 280), S.HUD_MAX_COMBO % int(snap["max_combo"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Kit.C_DIM)
	# 宝石(FR-6): 合計と、連鎖の途中で拾った保留 × 連鎖数(確定の時に入る)
	hud.draw_string(font, Vector2(right + 48, 540), S.HUD_GEMS, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Kit.C_DIM)
	hud.draw_string(font, Vector2(right + 48, 580), str(int(snap["gems_total"])), HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Kit.C_GEM)
	var pending := int(snap["combo"]["gems_pending"])
	if pending > 0 and count > 0:
		hud.draw_string(font, Vector2(right + 48, 616), S.HUD_GEMS_PENDING % [pending, count], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Kit.C_TEXT)
	var t := fx.popup_t(now)
	if t >= 0.0:
		var fade := 1.0 if t < 0.7 else 1.0 - (t - 0.7) / 0.3
		var big := int(64 * (1.0 + 0.35 * maxf(0.0, 1.0 - t * 6.0)))
		var text := S.POPUP % int(fx.popup["count"])
		var y := 420.0 - 30.0 * t
		hud.draw_string_outline(font, Vector2(right, y), text, HORIZONTAL_ALIGNMENT_CENTER, band_r, big, 12, Color(Kit.C_LINE, fade))
		hud.draw_string(font, Vector2(right, y), text, HORIZONTAL_ALIGNMENT_CENTER, band_r, big, Color(Kit.C_POPUP, fade))
	var msg := S.DOWN if world.state() == "down" else (S.CLEARED if world.state() == "cleared" else "")
	if msg != "":
		hud.draw_string_outline(font, Vector2(B.SHAFT_X, 340), msg, HORIZONTAL_ALIGNMENT_CENTER, B.SHAFT_W, 20, 8, Kit.C_LINE)
		hud.draw_string(font, Vector2(B.SHAFT_X, 340), msg, HORIZONTAL_ALIGNMENT_CENTER, B.SHAFT_W, 20, Kit.C_TEXT)


## 次の記録を流し始める。全部終わったら _smoke_end。
func _smoke_next() -> void:
	_smoke_run += 1
	if _smoke_run >= Replay.SMOKE.size():
		_smoke_end(true)
		return
	_smoke_rec = Replay.load_replay(Replay.SMOKE[_smoke_run])
	_smoke_counts = {}
	_smoke_inputs = Replay.expand(_smoke_rec.get("inputs", []))
	_smoke_pos = 0
	world = Replay.world_of(_smoke_rec)
	_restart()


## 1 本の記録が終わった(end_state は止まった時の状態)。記録の expect と比べて印字し、次へ。
func _smoke_finish_run(end_state: String = "playing") -> void:
	var run_name: String = Replay.SMOKE[_smoke_run]
	var miss := Replay.unmet(_smoke_rec, _smoke_counts, end_state)
	if end_state == "down" and int(_smoke_counts.get("restart", 0)) < 1:
		miss.append("体力 0 から区域の頭へ戻らなかった")
	var keys := _smoke_counts.keys()
	keys.sort()
	print("SMOKE run=%s end=%s %s%s" % [run_name, end_state, " ".join(keys.map(func(k: String) -> String: return "%s=%d" % [k, _smoke_counts[k]])),
		"" if miss.is_empty() else "  NG " + "; ".join(miss)])
	_smoke_failed.append_array(miss)
	_smoke_next()


func _smoke_end(finished: bool) -> void:
	var frames := actor.frames_seen if actor != null else 0
	print("SMOKE runs=%d/%d sfx=%d draws=%d robot_frames=%d" % [_smoke_run, Replay.SMOKE.size(), sfx.played, _draws, frames])
	var ok: bool = finished and _smoke_failed.is_empty() and _draws > 0 and frames > 0
	if ok:
		print("SMOKE_OK")
	get_tree().quit(0 if ok else 1)
