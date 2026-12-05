# 1 回の潜りの全状態と step()(§9.2): 穴のマス目・ロボ・敵・連鎖・ヒットストップ。core は ui を知らない(RefCounted だけ)。
# 踏む・被弾の判定は stomp.gd、動きは robot.gd・enemy_kinds.gd。同じ種・同じ入力の列なら snapshot は毎回同じ(INV-1)。
# Phase 1 は区域 1 の固定の 3 区画だけ。抜けたら area_clear で止まる(休み部屋は Phase 3)。体力 0 で止まり、ui が restart_area() を呼ぶ(D-7)。
extends RefCounted

const B := preload("res://core/balance.gd")
const Rng := preload("res://core/rng.gd")
const Tiles := preload("res://core/tiles.gd")
const Robot := preload("res://core/robot.gd")
const Combo := preload("res://core/combo.gd")
const Kinds := preload("res://core/enemy_kinds.gd")
const Stomp := preload("res://core/stomp.gd")
const Shaft := preload("res://core/shaft.gd")
const ChunkStore := preload("res://core/chunk_store.gd")

const BUTTONS := ["jump", "stomp", "down"]

var seed_value := 0
var mode := "normal"  # いつもの潜り。今日の潜り(daily)は Phase 3
var area := 1
var rng: Rng  # Phase 1 では使わない(候補の区画を種で選ぶのは Phase 2)。種は INV-1 の口として持つ
var errors: Array = []
var names: Array = []  # 並べた区画の名前(上から)
var tick := 0
var hitstop_left := 0
var tiles: Tiles
var robot: Robot
var enemies: Array = []  # Kinds.Enemy、id の小さい順
var combo := Combo.new()
var gems_total := 0  # 宝石は Phase 2
var max_combo := 0
var _layout: Dictionary = {}
var _state := "playing"
var _events: Array = []
var _prev := {"jump": false, "stomp": false, "down": false}
var _latched := {}  # ヒットストップの間に押した瞬間(明けた tick に効かせる)


## order を渡すと、その区画をこの順に積む(テスト)。省くと区域 1 を data から組む。
func _init(seed_in: int, mode_in: String = "normal", order: Array = []) -> void:
	seed_value = seed_in
	mode = mode_in
	rng = Rng.new(seed_in)
	if order.is_empty():
		var loaded := ChunkStore.load_area(area)
		errors.append_array(loaded["errors"])
		_layout = Shaft.build(ChunkStore.area_def(area), loaded["chunks"], rng)
	else:
		_layout = Shaft.assemble(order)
	errors.append_array(_layout["errors"])
	names = _layout["names"]
	if _layout["rows"].is_empty():
		_state = "error"
		return
	restart_area()


## 区域の頭からやり直す(D-7: 体力は全快。やり直しの長押しもここ)。
func restart_area() -> void:
	tiles = Tiles.new(_layout["rows"])
	robot = Robot.new(_layout["start"])
	enemies = []
	for i in _layout["enemies"].size():
		var d: Dictionary = _layout["enemies"][i]
		var e := Kinds.Enemy.new()
		e.id = i
		e.kind = d["kind"]
		e.pos = d["pos"]
		e.gentle = d["gentle"]
		e.chunk = d["chunk"]
		enemies.append(e)
	combo = Combo.new()
	hitstop_left = 0
	_latched.clear()
	_state = "playing"


func state() -> String:
	return _state


func events() -> Array:
	var out := _events
	_events = []
	return out


func step(input: Dictionary) -> void:
	tick += 1
	var edges := {}
	for k: String in BUTTONS:
		var now := bool(input[k])
		edges[k + "_pressed"] = now and not _prev[k]
		_prev[k] = now
	if _state != "playing":
		return
	if hitstop_left > 0:  # 止めの間は進めない。押した瞬間は貯める(共通 §4)
		hitstop_left -= 1
		for k: String in edges:
			_latched[k] = _latched.get(k, false) or edges[k]
		return
	for k: String in _latched:
		edges[k] = edges[k] or _latched[k]
	_latched.clear()

	for e: Dictionary in robot.step(input, edges, tiles):
		_events.append(e)
		if e["type"] == "land":
			_bank()
	for en: Kinds.Enemy in enemies:
		Kinds.step(en, tiles)
	var res := Stomp.resolve(robot, enemies, combo, bool(input["stomp"]))
	_events.append_array(res["events"])
	hitstop_left = maxi(hitstop_left, res["hitstop"])
	max_combo = maxi(max_combo, combo.count)
	if robot.hp <= 0:
		_state = "down"
	elif robot.pos.y - B.ROBOT_H > tiles.height:
		_bank()  # 区域の終わりは着地と同じに数える(Phase 3 で休み部屋の床になる)
		_state = "cleared"
		_events.append({"type": "area_clear", "area": area})


func _bank() -> void:
	var e := combo.bank()
	if not e.is_empty():
		gems_total += int(e["gems"])
		_events.append(e)


static func _xy(v: Vector2) -> Array:
	return [v.x, v.y]


## 描くための状態(§9.3)。位置と速さは [x, y] の数。
func snapshot() -> Dictionary:
	var near: Array = []
	if robot != null:
		for e: Kinds.Enemy in enemies:
			if e.alive and absf(e.pos.y - robot.pos.y) < B.NEAR_PX:
				near.append({"id": e.id, "kind": e.kind, "pos": _xy(e.pos), "dir": e.dir, "gentle": e.gentle})
	var r := {}
	if robot != null:
		r = {"pos": _xy(robot.pos), "vel": _xy(robot.vel), "anim": robot.anim(), "hp": robot.hp, "invuln": robot.invuln,
			"dives": robot.dives, "diving": robot.diving, "facing": robot.facing, "on_ground": robot.on_ground}
	return {
		"tick": tick,
		"state": _state,
		"robot": r,
		"combo": {"count": combo.count, "gems_pending": combo.gems_pending},
		"gems_total": gems_total,
		"max_combo": max_combo,
		"enemies_near": near,
		"tiles_changed": [],  # 壊せる床は Phase 2
		"depth_px": robot.pos.y if robot != null else 0.0,
		"area": area,
		"hitstop_left": hitstop_left,
	}
