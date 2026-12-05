# ロボの動きを tick の単位で確かめる(FR-1・FR-2・D-3): 落ちる速さの上限・跳ぶのは地面から・空中の左右・壁・急降下の出し方と終わり。
# 作り物の区画は chunk() で作る(区域 2 の扱い = 区画 1 の決まりが効かない)。
extends "res://tests/suite.gd"

const B := preload("res://core/balance.gd")
const World := preload("res://core/world.gd")
const Replay := preload("res://core/replay.gd")

const IDLE := {"move": 0, "down": false, "jump": false, "stomp": false}


## 作り物の区画。rows を省くと、左右が壁で一番下が床の箱。enemies は [[kind, 列, 行], ...]。
static func chunk(enemies: Array = [], rows: Array = [], area: int = 2, fixed: Variant = null) -> Dictionary:
	if rows.is_empty():
		for r in B.CHUNK_ROWS - 1:
			rows.append("#............#")
		rows.append("##############")
	var list: Array = []
	for en: Array in enemies:
		list.append({"kind": en[0], "cell": [en[1], en[2]]})
	return {"version": 1, "name": "test", "area": area, "fixed_index": fixed, "top_open": [4, 9], "bottom_open": [4, 9],
		"rows": rows, "enemies": list}


static func world_with(enemies: Array = [], rows: Array = []) -> World:
	return World.new(1, "normal", [chunk(enemies, rows)])


static func inp(keys: String) -> Dictionary:
	return Replay.input_of(keys)


## 地面に立つまで何もしないで進める。
static func settle(w: World) -> void:
	for i in 400:
		w.step(IDLE)
		if w.robot.on_ground:
			return


func test_fall_speed_capped() -> bool:
	var w := world_with()
	var top := 0.0
	for i in 60:
		w.step(IDLE)
		top = maxf(top, w.robot.vel.y)
	eq(top, B.MAX_FALL, "落ちる速さの上限(FR-2)")
	ok(w.robot.vel.y <= B.MAX_FALL, "上限を超えない")
	return true


func test_land_on_floor_and_jump_only_from_ground() -> bool:
	var w := world_with()
	settle(w)
	ok(w.robot.on_ground, "床に着いた")
	eq(w.robot.pos.y, 17.0 * B.TILE_PX, "足元は床の上の面")
	w.step(inp("J"))
	eq(w.robot.vel.y, -B.JUMP_V + 0.0, "地面から跳ぶ(FR-1)")
	var top := w.robot.pos.y
	var start := 17.0 * B.TILE_PX
	for i in 200:
		w.step(inp("J") if i % 2 == 0 else IDLE)  # 空中で押し直しても跳ばない
		top = minf(top, w.robot.pos.y)
		if w.robot.on_ground:
			break
	var want := B.JUMP_V * B.JUMP_V / (2.0 * B.G)
	ok(absf((start - top) - want) < 8.0, "跳ぶ高さ %.0f px が約 %.0f px" % [start - top, want])
	ok(w.robot.on_ground, "戻ってきた")
	return true


func test_air_control_and_walls() -> bool:
	var w := world_with()
	w.robot.pos = Vector2(280, 200)
	w.step(inp("R"))
	ok(w.robot.vel.x > 0.0 and w.robot.vel.x < B.MOVE_SPEED, "空中は AIR_ACCEL で速くなる")
	var need := ceili(B.MOVE_SPEED / (B.AIR_ACCEL * B.DT))
	for i in need:
		w.step(inp("R"))
	eq(w.robot.vel.x, B.MOVE_SPEED, "空中でも MOVE_SPEED まで(FR-1)")
	for i in 400:
		w.step(inp("R"))
	eq(w.robot.pos.x, 13.0 * B.TILE_PX - B.ROBOT_W / 2, "右の壁で止まる")
	ok(w.robot.on_ground, "床に着いている")
	eq(w.robot.vel.x, 0.0, "壁に当たると横の速さは 0")
	return true


func test_dive_needs_charge_and_air() -> bool:
	var w := world_with()
	w.robot.pos = Vector2(280, 120)
	w.step(inp("DS"))
	ok(not w.robot.diving, "溜まりが 0 なら急降下しない")
	w.robot.dives = 2
	w.step(inp("DS"))
	ok(not w.robot.diving, "押しっぱなしでは出ない(押した瞬間だけ)")
	w.step(inp("D"))
	w.step(inp("DS"))
	ok(w.robot.diving, "空中で下 + 踏むボタン(D-3)")
	eq(w.robot.dives, 1, "1 つ使う")
	eq(w.robot.vel, Vector2(0.0, B.DIVE_SPEED), "まっすぐ下へ DIVE_SPEED(FR-2)")
	var seen := w.events().filter(func(e: Dictionary) -> bool: return e["type"] == "dive_start").size()
	eq(seen, 1, "dive_start は 1 回")
	for i in 120:
		w.step(inp("DS"))
		if w.robot.on_ground:
			break
	ok(w.robot.on_ground and not w.robot.diving, "着地で急降下が終わる")
	eq(w.robot.dives, 1, "着地では溜まらない")
	w.step(IDLE)
	w.step(inp("DS"))
	ok(not w.robot.diving, "地面では急降下しない")
	return true


func test_dive_from_down_edge_with_stomp_held() -> bool:
	var w := world_with()
	w.robot.pos = Vector2(280, 120)
	w.robot.dives = 1
	w.step(inp("S"))
	w.step(inp("DS"))
	ok(w.robot.diving, "踏むボタンを押したまま下を押した瞬間でも出る")
	return true


func test_dive_ignores_left_right() -> bool:
	# Phase 2 の決定(2026-12-05): 急降下中の左右は効かない(今のまま)
	var w := world_with()
	w.robot.pos = Vector2(280, 120)
	w.robot.dives = 1
	w.step(inp("D"))
	w.step(inp("DS"))
	var x := w.robot.pos.x
	for i in 10:
		w.step(inp("RDS"))
	ok(w.robot.diving, "急降下中")
	eq(w.robot.pos.x, x, "急降下中は右を押しても横へ動かない")
	return true


func test_anim_names() -> bool:
	var w := world_with()
	w.step(IDLE)
	eq(w.robot.anim(), "fall", "落ちている")
	settle(w)
	w.step(IDLE)
	eq(w.robot.anim(), "idle", "立っている")
	w.step(inp("R"))
	eq(w.robot.anim(), "roll", "転がる")
	w.step(inp("J"))
	eq(w.robot.anim(), "jump", "跳ぶ")
	return true
