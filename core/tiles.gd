# 穴のマス目(区画の rows を上から積んだ物)と、箱をマス目の中で動かす当たり。座標は §9.4(穴の左の壁の内側が x = 0、下が正)。
# マス: 「#」壁・「.」空・「-」足場(上の面にだけ立てる。下と横からは抜けられる)・「x」壊せる床(急降下で割れる)・「*」とげの床(立つと痛い。判定は stomp.gd)。
# 穴の左右の外と頭より上は壁。最後の行より下は空(そこへ抜けたら区域の終わり。world が見る)。割れた床は changed に残す(restart で元に戻す)。
extends RefCounted

const B := preload("res://core/balance.gd")
const BLOCK := "#x*"  # 箱が通れないマス

var rows: PackedStringArray = []
var height := 0.0  # 穴の深さ(px)
var changed: Array = []  # 割れたマス [[列, 行], ...](割れた順)


func _init(all_rows: PackedStringArray) -> void:
	rows = all_rows.duplicate()  # 割ると書き換えるので、区域の元の rows とは分ける
	height = float(rows.size() * B.TILE_PX)


## マスの文字。穴の左右の外と頭より上は「#」、最後の行より下は「.」。
func cell(c: int, r: int) -> String:
	if c < 0 or c >= B.CHUNK_COLS or r < 0:
		return "#"
	if r >= rows.size():
		return "."
	return rows[r][c]


## 箱が通れないマス(壁・壊せる床・とげの床)。
func solid(c: int, r: int) -> bool:
	return cell(c, r) in BLOCK


## 上に立てるマス(通れないマスと足場)。歩く敵の足元が見る。
func standable(c: int, r: int) -> bool:
	return solid(c, r) or cell(c, r) == "-"


## 箱 [x0, x1) × [y0, y1) が通れないマスに重なるか。
func box_hits(x0: float, y0: float, x1: float, y1: float) -> bool:
	var t := float(B.TILE_PX)
	for r in range(floori(y0 / t), floori((y1 - B.EPS) / t) + 1):
		for c in range(floori(x0 / t), floori((x1 - B.EPS) / t) + 1):
			if solid(c, r):
				return true
	return false


## 足元の点の真下のマスの文字の列(足元がマスの上の面にぴったりの時だけ。でなければ空)。
func _under(foot: Vector2, w: float) -> Array:
	var t := float(B.TILE_PX)
	var r := floori(foot.y / t)
	if not is_equal_approx(foot.y, r * t):
		return []
	var out: Array = []
	for c in range(floori((foot.x - w / 2) / t), floori((foot.x + w / 2 - B.EPS) / t) + 1):
		out.append(cell(c, r))
	return out


## 足元の点 foot・幅 w の箱が、真下のマス(壁・壊せる床・とげの床・足場)の上の面に立っているか。
func on_ground(foot: Vector2, w: float) -> bool:
	return _under(foot, w).any(func(ch: String) -> bool: return ch in BLOCK or ch == "-")


## 真下にとげの床があるか(立っている時。痛いかどうかは stomp.gd が決める)。
func on_spike(foot: Vector2, w: float) -> bool:
	return _under(foot, w).has("*")


## 箱を vel で dt だけ動かす(横 → 縦の順。1 tick の動きは 1 マスより短い)。{pos, vel, landed, wall, broken}。
## breaker(急降下)なら、下へ動いて重なった壊せる床を割ってから当たりを見る。足場は上から面をまたいだ時だけ止める。
func move(foot: Vector2, vel: Vector2, w: float, h: float, dt: float, breaker: bool = false) -> Dictionary:
	var t := float(B.TILE_PX)
	var p := foot
	var v := vel
	var wall := false
	var landed := false
	var broken: Array = []
	p.x += v.x * dt
	if box_hits(p.x - w / 2, p.y - h, p.x + w / 2, p.y):
		wall = true
		if v.x > 0:
			p.x = floorf((p.x + w / 2) / t) * t - w / 2
		else:
			p.x = ceilf((p.x - w / 2) / t) * t + w / 2
		v.x = 0.0
	var old_y := p.y
	p.y += v.y * dt
	if breaker and v.y > 0:
		broken = _break(p.x - w / 2, p.y - h, p.x + w / 2, p.y)
	if box_hits(p.x - w / 2, p.y - h, p.x + w / 2, p.y):
		if v.y > 0:
			p.y = floorf(p.y / t) * t
			landed = true
		else:
			p.y = ceilf((p.y - h) / t) * t + h
		v.y = 0.0
	elif v.y > 0:
		var top := floorf(p.y / t) * t  # この tick にまたいだかもしれない面
		if old_y <= top and p.y > top and _under(Vector2(p.x, top), w).has("-"):
			p.y = top
			v.y = 0.0
			landed = true
	return {"pos": p, "vel": v, "landed": landed, "wall": wall, "broken": broken}


func _break(x0: float, y0: float, x1: float, y1: float) -> Array:
	var t := float(B.TILE_PX)
	var out: Array = []
	for r in range(floori(y0 / t), floori((y1 - B.EPS) / t) + 1):
		for c in range(floori(x0 / t), floori((x1 - B.EPS) / t) + 1):
			if cell(c, r) == "x" and r < rows.size():
				rows[r] = rows[r].substr(0, c) + "." + rows[r].substr(c + 1)
				out.append([c, r])
	changed.append_array(out)
	return out
