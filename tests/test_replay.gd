# 記録の再生(data/replays/area1.json)で、区域 1 の最初の 3 区画を通しで遊べること。AC-4・INV-1。
# 区画 1 で踏む、区画 2 で 3 連鎖以上を確定、区画 3 で急降下でとげの敵を倒し、area_clear まで。--smoke も同じ記録を流す。
extends "res://tests/suite.gd"

const B := preload("res://core/balance.gd")
const World := preload("res://core/world.gd")
const Replay := preload("res://core/replay.gd")
const ChunkStore := preload("res://core/chunk_store.gd")


## 記録を流して {world, events, snaps}。events には起きた時のロボの区画(chunk)を足す。
static func play(replay_name: String = "area1") -> Dictionary:
	var rec := Replay.load_replay(replay_name)
	var w := Replay.world_of(rec)
	var ev: Array = []
	var snaps: Array = []
	for inp: Dictionary in Replay.expand(rec["inputs"]):
		w.step(inp)
		for e: Dictionary in w.events():
			e["chunk"] = floori(w.robot.pos.y / (B.CHUNK_ROWS * B.TILE_PX))
			ev.append(e)
		snaps.append(JSON.stringify(w.snapshot()))
		if w.state() != "playing":
			break
	return {"world": w, "events": ev, "snaps": snaps}


func test_ac4_same_seed_same_inputs_same_snapshot() -> bool:
	var a := play()
	var b := play()
	eq(a["snaps"].size(), b["snaps"].size(), "同じ長さ")
	eq(a["snaps"][-1], b["snaps"][-1], "最後の snapshot が同じ(AC-4)")
	eq(a["snaps"], b["snaps"], "全部の tick の snapshot が同じ(INV-1)")
	return true


func test_replay_clears_first_three_chunks() -> bool:
	var r := play()
	var w: World = r["world"]
	var ev: Array = r["events"]
	eq(w.state(), "rest", "3 区画を抜けた")
	var of := func(t: String, chunk: int) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e["type"] == t and int(e["chunk"]) == chunk)
	ok(of.call("stomp", 0).size() >= 2, "区画 1 で踏んだ")
	var banks: Array = of.call("combo_bank", 1)
	ok(banks.any(func(e: Dictionary) -> bool: return int(e["count"]) >= 3), "区画 2 で 3 連鎖以上を確定(§1 の成功の状態 1)")
	ok(of.call("dive_kill", 2).filter(func(e: Dictionary) -> bool: return e["enemy"]["kind"] == "urchin").size() >= 2, "区画 3 で急降下でとげの敵を倒した")
	eq(ev.filter(func(e: Dictionary) -> bool: return e["type"] == "area_clear").size(), 1, "area_clear")
	eq(w.robot.hp, B.PLAYER_HP, "被弾せずに通した")
	return true


func test_area_clear_rests_heals_then_bottom() -> bool:
	# 区域を抜けると休み部屋(rest): 連鎖は確定し、体力が全快(D-7・FR-11)。先へ進むと、次の区域が無いので底(FR-12。Phase 3 は区域 1 だけ)
	var w := World.new(42)
	eq(w.state(), "playing", "種 42 の区域 1")
	w.robot.hp = 2
	w.combo.add(2)
	w.robot.pos = Vector2(260, w.tiles.height + B.ROBOT_H + 1.0)
	w.robot.on_ground = false
	w.step(Replay.input_of(""))
	var ev := w.events()
	eq(w.state(), "rest", "休み部屋")
	eq(w.robot.hp, B.PLAYER_HP, "体力が全快")
	ok(ev.any(func(e: Dictionary) -> bool: return e["type"] == "combo_bank" and int(e["count"]) == 2), "連鎖は着地と同じに確定")
	ok(ev.any(func(e: Dictionary) -> bool: return e["type"] == "area_clear" and int(e["area"]) == 1), "area_clear {area: 1}")
	var t0 := w.tick
	var p0 := w.robot.pos
	w.step(Replay.input_of("J"))
	eq(w.robot.pos, p0, "休み部屋の間は動かない")
	w.next_area()
	eq(w.state(), "bottom", "区域 2 が無いので底")
	eq(w.events().map(func(e: Dictionary) -> String: return e["type"]), ["bottom"], "bottom の event")
	w.next_area()
	eq(w.events(), [], "底からは進まない")
	ok(w.tick >= t0, "tick は戻らない")
	# 記録(区画を名指し)の潜りも、抜けたら底
	var r := play()
	var w2: World = r["world"]
	w2.next_area()
	eq(w2.state(), "bottom", "記録の潜りも底")
	# 今日の潜りの印と種は snapshot に出る(結果の画面が使う)
	var d := World.new(113175711, "daily")
	eq([d.snapshot()["mode"], d.snapshot()["seed"]], ["daily", 113175711], "mode と seed")
	return true


func test_smoke_area1_clears_whole_area() -> bool:
	# --smoke のいつもの潜りの記録: 種 42 の区域 1 の 12 区画を通して休み部屋まで(tools/run_bot.gd が探した入力)。2 回流して同じ(INV-1)
	var rec := Replay.load_replay("smoke_area1")
	eq(rec["chunks"], World.new(42).names, "種 42 で組んだ区域 1 と同じ 12 区画")
	var r := Replay.run(rec)
	eq(r["state"], "rest", "区域 1 を抜けて休み部屋")
	eq(Replay.unmet(rec, r["counts"], r["state"]), [], "記録の expect")
	var w: World = r["world"]
	ok(w.robot.pos.y > float(12 * B.CHUNK_ROWS * B.TILE_PX), "12 区画の下まで落ちた")
	ok(_twice_same(rec), "2 回流して同じ snapshot")
	return true


func test_restart_area_resets() -> bool:
	var r := play()
	var w: World = r["world"]
	w.restart_area()
	eq(w.state(), "playing", "やり直しで動き出す")
	ok(w.enemies.all(func(e: Variant) -> bool: return e.alive), "敵が戻る")
	eq(w.robot.hp, B.PLAYER_HP, "体力は全快(D-7)")
	eq(w.robot.dives, 0, "急降下の溜まりは 0")
	eq(w.robot.pos.y, float(B.TILE_PX), "区域の頭")
	return true


func test_hp_zero_stops_world() -> bool:
	var w := World.new(42)
	w.robot.hp = 1
	w.robot.pos = Vector2(300, 1600)  # 区画 3 のとげの敵の上
	w.robot.on_ground = false
	for i in 120:
		w.step(Replay.input_of(""))
		if w.state() != "playing":
			break
	eq(w.state(), "down", "体力 0 で止まる(D-7。ui が区域の頭へ戻す)")
	return true


func test_smoke_replays_meet_expect() -> bool:
	# --smoke が流す記録が全部、記録の expect のとおりになる(新しい敵・被弾・体力 0 を含む)
	for n: String in Replay.SMOKE:
		var rec := Replay.load_replay(n)
		ok(not rec.is_empty(), "%s を読める" % n)
		var r := Replay.run(rec)
		eq(Replay.unmet(rec, r["counts"], r["state"]), [], "%s の expect" % n)
	return true


## 記録を 2 回流して、全部の tick の snapshot が同じか(INV-1)。
static func _twice_same(rec: Dictionary) -> bool:
	var a: Array = []
	var b: Array = []
	for out: Array in [a, b]:
		var w := Replay.world_of(rec)
		for inp: Dictionary in Replay.expand(rec["inputs"]):
			w.step(inp)
			w.events()
			out.append(JSON.stringify(w.snapshot()))
	return a == b and not a.is_empty()


func test_inv1_all_replays_and_seeded_area() -> bool:
	# Phase 2 の物(弾・turret の数え・宙の敵の揺れ・宝石・割れた床)を含む記録も、2 回流して同じ(INV-1・AC-4)
	for n: String in Replay.SMOKE:
		ok(_twice_same(Replay.load_replay(n)), "%s を 2 回流して同じ snapshot" % n)
	# 区画を指定しない種 42 の区域 1(count 枚)に、area1 の入力を流しても同じ
	var rec := Replay.load_replay("area1")
	rec.erase("chunks")
	var w := Replay.world_of(rec)
	eq(w.errors, [], "種 42 で区域 1 を組み立てた")
	eq(w.names.size(), int(ChunkStore.area_def(1)["count"]), "count 枚")
	ok(_twice_same(rec), "種 42 の区域 1 で 2 回流して同じ snapshot")
	return true
