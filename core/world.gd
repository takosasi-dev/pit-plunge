# 1 回の潜りの全状態と step()(§9.2): 穴のマス目・ロボ・敵・弾・宝石・連鎖・ヒットストップ。core は ui を知らない(RefCounted だけ)。
# 踏む・被弾の判定は stomp.gd、動きは robot.gd・enemy_kinds.gd。同じ種・同じ入力の列なら snapshot は毎回同じ(INV-1)。
# 区域の区画を種で並べ(shaft.gd)、最後の区画を抜けたら area_clear で休み部屋(rest。体力が全快)。ui が next_area() で次の区域か底(bottom)へ。
# 体力 0 で止まり(down)、ui が restart_area() を呼ぶ(D-7)。mode は normal(いつもの潜り)か daily(今日の潜り。種は ui が day_index で作る)。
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
var mode := "normal"  # normal(いつもの潜り)・daily(今日の潜り)
var area := 1
var rng: Rng  # 区画を候補から選ぶのに使う(組み立ての時だけ。敵の動きには使わない)
var errors: Array = []
var names: Array = []  # 並べた区画の名前(上から)
var tick := 0
var hitstop_left := 0
var tiles: Tiles
var robot: Robot
var enemies: Array = []  # Kinds.Enemy、id の小さい順
var shots: Array = []  # Kinds.Shot(turret の弾)
var gems: Array = []  # 宙に止まった宝石 {id, pos: Vector2, value, ready: 拾えるようになる tick}
var combo := Combo.new()
var gems_total := 0
var max_combo := 0
var kills := 0  # 倒した数(結果の画面)
var depth_base := 0.0  # 前の区域までの深さ(px。区域ごとに穴の座標は 0 から)
var ordered := false  # 記録が区画を名指しした潜り(区域 1 だけ。次の区域へ進まず底になる)
var _gem_id := 0
var _layout: Dictionary = {}
var _state := "playing"
var _events: Array = []
var _prev := {"jump": false, "stomp": false, "down": false}
var _latched := {}  # ヒットストップの間に押した瞬間(明けた tick に効かせる)


## order を渡すと、その区画をこの順に積む(テスト・smoke の記録)。省くと区域 1 を data から種で組む。
func _init(seed_in: int, mode_in: String = "normal", order: Array = []) -> void:
	seed_value = seed_in
	mode = mode_in
	rng = Rng.new(seed_in)
	ordered = not order.is_empty()
	if ordered:
		_layout = Shaft.assemble(order)
		errors.append_array(_layout["errors"])
		names = _layout["names"]
		restart_area()
	else:
		_build_area()


## data から区域 area を種で組んで頭から始める。組めなければ error(§10。ui がタイトルに理由を出す)。
func _build_area() -> void:
	var loaded := ChunkStore.load_area(area)
	errors.append_array(loaded["errors"])
	_layout = Shaft.build(ChunkStore.area_def(area), loaded["chunks"], rng)
	errors.append_array(_layout["errors"])
	names = _layout["names"]
	if _layout["rows"].is_empty():
		_state = "error"
		return
	restart_area()


## 休み部屋から先へ(FR-11・FR-12): data に次の区域があればそこを組んで頭から、無ければ底(bottom)。
func next_area() -> void:
	if _state != "rest":
		return
	if ordered or ChunkStore.area_def(area + 1).is_empty():
		_state = "bottom"
		_events.append({"type": "bottom"})
		return
	depth_base += tiles.height
	area += 1
	_build_area()


## 区域の頭からやり直す(D-7: 体力は全快。割れた床・敵・宝石も元に戻る。やり直しの長押しもここ)。
## 宝石の合計と最大連鎖は潜り全体の物なので戻さない。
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
		Kinds.setup(e, tiles)
		enemies.append(e)
	shots = []
	gems = []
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
		if e["type"] == "land" and not Stomp.spiked(robot, tiles):  # とげの床への着地は確定しない(被弾で失う)
			_bank()
	for en: Kinds.Enemy in enemies:
		var s := Kinds.step(en, tiles, robot.pos.y)
		if s != null:
			shots.append(s)
			_events.append({"type": "shot", "enemy": en.id})
	for s: Kinds.Shot in shots:
		Kinds.step_shot(s, tiles)
	var res := Stomp.resolve(robot, enemies, combo, bool(input["stomp"]), shots, tiles)
	shots = shots.filter(func(s: Kinds.Shot) -> bool: return s.alive)
	for e: Dictionary in res["events"]:
		_events.append(e)
		if e["type"] == "dive_kill" or (e["type"] == "stomp" and not e.get("flip", false)):
			_drop_gem(e["enemy"])
	_pick_gems()
	hitstop_left = maxi(hitstop_left, res["hitstop"])
	max_combo = maxi(max_combo, combo.count)
	if robot.hp <= 0:
		_state = "down"
	elif robot.pos.y - B.ROBOT_H > tiles.height:
		_bank()  # 区域の終わりは着地と同じに数える(休み部屋に降りる)
		robot.hp = B.PLAYER_HP  # 区域を抜けると体力が全快(D-7・FR-11)
		_state = "rest"
		_events.append({"type": "area_clear", "area": area})


## 倒した敵の真ん中に宝石を置く(FR-6)。
func _drop_gem(enemy: Dictionary) -> void:
	kills += 1
	var s: Array = B.ENEMY_SIZE[enemy["kind"]]
	gems.append({"id": _gem_id, "pos": Vector2(enemy["pos"][0], enemy["pos"][1] - float(s[1]) / 2),
		"value": int(B.GEM_VALUE[enemy["kind"]]), "ready": tick + B.GEM_PICK_DELAY})
	_gem_id += 1


## ロボが触れた宝石を拾う。連鎖の途中なら保留(確定の時に倍率)、でなければその場で入る。
func _pick_gems() -> void:
	var rb := robot.box()
	var half := B.GEM_SIZE / 2
	var keep: Array = []
	for g: Dictionary in gems:
		if tick >= int(g["ready"]) and rb.intersects(Rect2(g["pos"] - Vector2(half, half), Vector2(B.GEM_SIZE, B.GEM_SIZE))):
			var pending := combo.add_gem(int(g["value"]))
			if not pending:
				gems_total += int(g["value"])
			_events.append({"type": "gem", "value": g["value"], "pending": pending})
		else:
			keep.append(g)
	gems = keep


func _bank() -> void:
	var e := combo.bank()
	if not e.is_empty():
		gems_total += int(e["gems"])
		_events.append(e)


static func _xy(v: Vector2) -> Array:
	return [v.x, v.y]


## 描くための状態(§9.3)。位置と速さは [x, y] の数。§9.3 に足した欄: robot.facing・on_ground、enemies_near の dir・gentle・flipped・warn、
## shots_near・gems_near・max_combo・kills・state・mode・seed。tiles_changed は区域の頭から割れたマスの全部。
func snapshot() -> Dictionary:
	var near: Array = []
	var shots_near: Array = []
	var gems_near: Array = []
	if robot != null:
		var near_y := func(y: float) -> bool: return absf(y - robot.pos.y) < B.NEAR_PX
		for e: Kinds.Enemy in enemies:
			if e.alive and near_y.call(e.pos.y):
				near.append({"id": e.id, "kind": e.kind, "pos": _xy(e.pos), "dir": e.dir, "gentle": e.gentle,
					"flipped": e.flipped, "warn": e.warn()})
		for s: Kinds.Shot in shots:
			if near_y.call(s.pos.y):
				shots_near.append({"pos": _xy(s.pos), "dir": s.dir})
		for g: Dictionary in gems:
			if near_y.call(g["pos"].y):
				gems_near.append({"id": g["id"], "pos": _xy(g["pos"]), "value": g["value"], "ready": tick >= int(g["ready"])})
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
		"kills": kills,
		"enemies_near": near,
		"shots_near": shots_near,
		"gems_near": gems_near,
		"tiles_changed": tiles.changed.duplicate() if tiles != null else [],
		"depth_px": depth_base + (robot.pos.y if robot != null else 0.0),
		"area": area,
		"hitstop_left": hitstop_left,
		"mode": mode,
		"seed": seed_value,
	}
