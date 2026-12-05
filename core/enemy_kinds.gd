# 敵の種類の決まり(§9.7)と動き。Phase 1 は blob(左右に歩く・踏める)と urchin(動かない・とげで踏めない)だけ。
# 大きさと速さは balance.gd。踏む・被弾の判定はここに書かない(stomp.gd。INV-2)。
# blob は壁か足元の切れ目で引き返し、落ちない(区画の外へ出ない。§10)。区画 1 の敵は動かない(§1 の表)。
extends RefCounted

const B := preload("res://core/balance.gd")
const Tiles := preload("res://core/tiles.gd")

const SOFT := {"blob": true, "urchin": false}  # 踏めるか
const WALKS := {"blob": true, "urchin": false}


class Enemy:
	var id := 0
	var kind := ""
	var pos := Vector2.ZERO  # 当たりの箱の下の真ん中
	var dir := -1
	var alive := true
	var gentle := false  # 区画 1 の敵: 動かない・横から触れても痛くない(D-4)
	var chunk := 0

	func size() -> Vector2:
		var s: Array = B.ENEMY_SIZE[kind]
		return Vector2(s[0], s[1])

	func box() -> Rect2:
		var s := size()
		return Rect2(pos.x - s.x / 2, pos.y - s.y, s.x, s.y)


static func step(e: Enemy, tiles: Tiles) -> void:
	if not e.alive or e.gentle or not WALKS[e.kind]:
		return
	var s := e.size()
	var nx := e.pos.x + e.dir * B.BLOB_SPEED * B.DT
	var t := float(B.TILE_PX)
	var front := nx + e.dir * s.x / 2
	var blocked := tiles.box_hits(nx - s.x / 2, e.pos.y - s.y, nx + s.x / 2, e.pos.y)
	var ground_ahead := tiles.solid(floori((front - e.dir * B.EPS) / t), floori((e.pos.y + 1.0) / t))
	if blocked or not ground_ahead:
		e.dir = -e.dir
	else:
		e.pos.x = nx
