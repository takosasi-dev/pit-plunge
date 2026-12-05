# 記録の再生(data/replays/area1.json)で、区域 1 の最初の 3 区画を通しで遊べること。AC-4・INV-1。
# 区画 1 で踏む、区画 2 で 3 連鎖以上を確定、区画 3 で急降下でとげの敵を倒し、area_clear まで。--smoke も同じ記録を流す。
extends "res://tests/suite.gd"

const B := preload("res://core/balance.gd")
const World := preload("res://core/world.gd")
const Replay := preload("res://core/replay.gd")


## 記録を流して {world, events, snaps}。events には起きた時のロボの区画(chunk)を足す。
static func play(replay_name: String = "area1") -> Dictionary:
	var rec := Replay.load_replay(replay_name)
	var w := World.new(int(rec["seed"]))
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
	eq(w.state(), "cleared", "3 区画を抜けた")
	var of := func(t: String, chunk: int) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e["type"] == t and int(e["chunk"]) == chunk)
	ok(of.call("stomp", 0).size() >= 2, "区画 1 で踏んだ")
	var banks: Array = of.call("combo_bank", 1)
	ok(banks.any(func(e: Dictionary) -> bool: return int(e["count"]) >= 3), "区画 2 で 3 連鎖以上を確定(§1 の成功の状態 1)")
	ok(of.call("dive_kill", 2).filter(func(e: Dictionary) -> bool: return e["enemy"]["kind"] == "urchin").size() >= 2, "区画 3 で急降下でとげの敵を倒した")
	eq(ev.filter(func(e: Dictionary) -> bool: return e["type"] == "area_clear").size(), 1, "area_clear")
	eq(w.robot.hp, B.PLAYER_HP, "被弾せずに通した")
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
