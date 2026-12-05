# 敵の種類の決まり(§9.7)と動き: blob・shell は歩く(壁か足元の切れ目で引き返し、落ちない。§10)、bat・jelly は宙で揺れる、
# urchin は動かない、turret は壁に付いて予兆の後に横へ撃つ(弾も動かす)。大きさと速さは balance.gd。区画 1 の敵は動かない(§1 の表)。
# 踏む・被弾の判定はここに書かない(stomp.gd。INV-2)。動きに乱数は使わない(敵ごとの経過 tick で決める。INV-1)。
extends RefCounted

const B := preload("res://core/balance.gd")
const Tiles := preload("res://core/tiles.gd")

const SOFT := {"blob": true, "bat": true, "urchin": false, "shell": true, "jelly": true, "turret": false}  # 踏めるか
const WALKS := {"blob": true, "bat": false, "urchin": false, "shell": true, "jelly": false, "turret": false}
const KINDS := ["blob", "bat", "urchin", "shell", "jelly", "turret"]


class Enemy:
	var id := 0
	var kind := ""
	var pos := Vector2.ZERO  # 当たりの箱の下の真ん中
	var home := Vector2.ZERO  # 置いた位置(宙の敵の揺れの中心)
	var dir := -1  # 歩く向き。turret は撃つ向き
	var alive := true
	var gentle := false  # 区画 1 の敵: 動かない・横から触れても痛くない(D-4)
	var chunk := 0
	var age := 0
	var flipped := false  # shell: 1 回踏まれてひっくり返った(もう歩かない)
	var timer := 0  # turret: 起きてからの tick(TURRET_PERIOD で撃って 0 へ)

	func size() -> Vector2:
		var s: Array = B.ENEMY_SIZE[kind]
		return Vector2(s[0], s[1])

	func box() -> Rect2:
		var s := size()
		return Rect2(pos.x - s.x / 2, pos.y - s.y, s.x, s.y)

	## turret の予兆の間か(撃つ前の TURRET_TELEGRAPH tick)。
	func warn() -> bool:
		return kind == "turret" and timer >= B.TURRET_PERIOD - B.TURRET_TELEGRAPH


class Shot:
	var pos := Vector2.ZERO  # 弾の真ん中
	var dir := 1
	var alive := true

	func box() -> Rect2:
		return Rect2(pos - Vector2.ONE * B.SHOT_SIZE / 2, Vector2.ONE * B.SHOT_SIZE)


## 置いた時の準備。turret は付いている壁の反対を向く(両側が壁でなければ左向き。区画の検査が壁の隣にしか置かせない)。
static func setup(e: Enemy, tiles: Tiles) -> void:
	e.home = e.pos
	if e.kind == "turret":
		var t := float(B.TILE_PX)
		e.dir = 1 if tiles.solid(floori(e.pos.x / t) - 1, floori((e.pos.y - 1.0) / t)) else -1


## 宙の敵の揺れ(区画の検査も使う)。
static func float_offset(kind: String, id: int, age: int) -> Vector2:
	var f: Array = B.FLOAT[kind]
	var a := TAU * age / float(f[2]) + id * B.FLOAT_PHASE_STEP
	return Vector2(float(f[0]) * sin(a), float(f[1]) * sin(2.0 * a))


## 1 tick 動かす。turret が撃てば弾を返す(撃たなければ null)。robot_y はロボの足元の y(turret が起きるか)。
static func step(e: Enemy, tiles: Tiles, robot_y: float) -> Shot:
	if not e.alive or e.gentle:
		return null
	e.age += 1
	if B.FLOAT.has(e.kind):
		e.pos = e.home + float_offset(e.kind, e.id, e.age)
	elif e.kind == "turret":
		return _turret(e, robot_y)
	elif WALKS[e.kind] and not e.flipped:
		_walk(e, tiles)
	return null


static func _walk(e: Enemy, tiles: Tiles) -> void:
	var s := e.size()
	var nx := e.pos.x + e.dir * float(B.WALK_SPEED[e.kind]) * B.DT
	var t := float(B.TILE_PX)
	var front := nx + e.dir * s.x / 2
	var blocked := tiles.box_hits(nx - s.x / 2, e.pos.y - s.y, nx + s.x / 2, e.pos.y)
	var ground_ahead := tiles.standable(floori((front - e.dir * B.EPS) / t), floori((e.pos.y + 1.0) / t))
	if blocked or not ground_ahead:
		e.dir = -e.dir
	else:
		e.pos.x = nx


static func _turret(e: Enemy, robot_y: float) -> Shot:
	if absf(e.pos.y - robot_y) > B.TURRET_WAKE_PX:
		e.timer = 0  # 寝ている間は数えない。起きたら最初から数えるので、予兆を飛ばして撃たない
		return null
	e.timer += 1
	if e.timer < B.TURRET_PERIOD:
		return null
	e.timer = 0
	var s := Shot.new()
	s.dir = e.dir
	s.pos = Vector2(e.pos.x + e.dir * (e.size().x + B.SHOT_SIZE) / 2, e.pos.y - e.size().y / 2)
	return s


## 弾を 1 tick 動かす。通れないマスか穴の外で消える。
static func step_shot(s: Shot, tiles: Tiles) -> void:
	s.pos.x += s.dir * B.SHOT_SPEED * B.DT
	var b := s.box()
	if tiles.box_hits(b.position.x, b.position.y, b.end.x, b.end.y):
		s.alive = false
