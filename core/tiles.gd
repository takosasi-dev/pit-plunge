# 穴のマス目(区画の rows を上から積んだ物)と、箱をマス目の中で動かす当たり。座標は §9.4(穴の左の壁の内側が x = 0、下が正)。
# Phase 1 のマスは「#」壁と「.」空だけ。足場「-」・壊せる床「x」・とげの床「*」は Phase 2(chunk_store の検査が落とす)。
# 穴の左右の外と頭より上は壁。最後の行より下は空(そこへ抜けたら区域の終わり。world が見る)。
extends RefCounted

const B := preload("res://core/balance.gd")

var rows: PackedStringArray = []
var height := 0.0  # 穴の深さ(px)


func _init(all_rows: PackedStringArray) -> void:
	rows = all_rows
	height = float(rows.size() * B.TILE_PX)


func solid(c: int, r: int) -> bool:
	if c < 0 or c >= B.CHUNK_COLS or r < 0:
		return true
	if r >= rows.size():
		return false
	return rows[r][c] == "#"


## 箱 [x0, x1) × [y0, y1) が壁のマスに重なるか。
func box_hits(x0: float, y0: float, x1: float, y1: float) -> bool:
	var t := float(B.TILE_PX)
	for r in range(floori(y0 / t), floori((y1 - B.EPS) / t) + 1):
		for c in range(floori(x0 / t), floori((x1 - B.EPS) / t) + 1):
			if solid(c, r):
				return true
	return false


## 足元の点 foot・幅 w・高さ h の箱が、真下に壁のマスを踏んでいるか(足元がマスの上の面にぴったり)。
func on_ground(foot: Vector2, w: float) -> bool:
	return box_hits(foot.x - w / 2, foot.y, foot.x + w / 2, foot.y + 1.0)


## 箱を vel で dt だけ動かす(横 → 縦の順。1 tick の動きは 1 マスより短い)。{pos, vel, landed, wall}。
func move(foot: Vector2, vel: Vector2, w: float, h: float, dt: float) -> Dictionary:
	var t := float(B.TILE_PX)
	var p := foot
	var v := vel
	var wall := false
	var landed := false
	p.x += v.x * dt
	if box_hits(p.x - w / 2, p.y - h, p.x + w / 2, p.y):
		wall = true
		if v.x > 0:
			p.x = floorf((p.x + w / 2) / t) * t - w / 2
		else:
			p.x = ceilf((p.x - w / 2) / t) * t + w / 2
		v.x = 0.0
	p.y += v.y * dt
	if box_hits(p.x - w / 2, p.y - h, p.x + w / 2, p.y):
		if v.y > 0:
			p.y = floorf(p.y / t) * t
			landed = true
		else:
			p.y = ceilf((p.y - h) / t) * t + h
		v.y = 0.0
	return {"pos": p, "vel": v, "landed": landed, "wall": wall}
