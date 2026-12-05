# 区画 1 枚が「上の口から下の口まで、跳ぶ・落ちる・急降下で通れるか」をマス目の上で調べる(§9.5・INV-3)。tools/check_chunks.gd・tests/walk_all.gd・テストが使う。
# 急降下の数は区画に入る時 0、区画の中で踏んで倒した敵(blob・bat・shell)の数だけ溜まる(上限 3)。上の口のどの列から入っても下の口へ抜けられれば通る。
# 辛めに近似する: 踏んだ後の跳ね返りは数えない・落ちながら横へは WALK_DRIFT_ROWS 行に 1 マス・跳ぶのは真上へ上がってから横・割った床は戻る扱い・とげの床に触れる道は使わない。
extends RefCounted

const B := preload("res://core/balance.gd")
const Kinds := preload("res://core/enemy_kinds.gd")

const ROWS := B.CHUNK_ROWS
const COLS := B.CHUNK_COLS


class Grid:
	var rows: Array = []
	var enemy_at := {}  # Vector2i → [番号(倒せる敵だけ。jelly は -1), kind]
	var jump := Vector2i.ZERO  # 跳ぶ [横のマス, 高さのマス]
	var jelly := Vector2i.ZERO  # jelly で跳ねる [横, 高さ]

	func ch(c: int, r: int) -> String:
		if c < 0 or c >= COLS or r < 0:
			return "#"
		return "." if r >= ROWS else rows[r][c]

	## 敵がいれば [番号, kind](倒した物・居ない所は空)。
	func enemy(c: int, r: int, mask: int) -> Array:
		var e: Array = enemy_at.get(Vector2i(c, r), [])
		if e.is_empty() or (e[0] >= 0 and mask & (1 << e[0])):
			return []
		return e

	## 急降下でない時に入れないマス(壁・壊せる床・とげの床・生きた硬い敵)。
	func blocked(c: int, r: int, mask: int) -> bool:
		if ch(c, r) in "#x*":
			return true
		var e := enemy(c, r, mask)
		return not e.is_empty() and not Kinds.SOFT[e[1]]


static func _reach(v: float, g: float) -> Vector2i:
	var t := float(B.TILE_PX)
	return Vector2i(floori(v / g * B.MOVE_SPEED / t), floori(v * v / (2.0 * g) / t))


## 理由の列を返す(空なら通れる)。区画の形の検査(chunk_store.validate)を通った物を渡す。
static func check(doc: Dictionary) -> Array:
	var g := Grid.new()
	g.rows = Array(doc["rows"])
	g.jump = _reach(B.JUMP_V, B.G)
	g.jelly = _reach(B.BOUNCE_HIGH_V, B.G)
	var n := 0
	for en: Dictionary in doc["enemies"]:
		var kill := -1
		if en["kind"] != "jelly":
			kill = n
			n += 1
		g.enemy_at[Vector2i(int(en["cell"][0]), int(en["cell"][1]))] = [kill, en["kind"]]
	var out: Array = []
	for c in range(int(doc["top_open"][0]), int(doc["top_open"][1]) + 1):
		if not _search(g, c):
			out.append("%s: 上の口の %d 列目から入ると、下の口へ抜けられない(INV-3)" % [doc.get("name", "?"), c])
	return out


## 状態は (列, 行, 立っているか, 横へ寄れるまでの行, 急降下の数, 倒した敵の印)。1 つの整数にして重ねない。
static func _key(c: int, r: int, stand: bool, k: int, d: int, mask: int) -> int:
	return ((((mask * 4 + d) * (B.WALK_DRIFT_ROWS + 1) + k) * 2 + int(stand)) * ROWS + r) * COLS + c


static func _search(g: Grid, start_c: int) -> bool:
	var seen := {}
	var queue: Array = [[start_c, 0, false, 0, 0, 0]]
	seen[_key(start_c, 0, false, 0, 0, 0)] = true
	var i := 0
	while i < queue.size():
		var s: Array = queue[i]
		i += 1
		for nx: Variant in _next(g, s):
			if nx == null:  # 下の口から抜けた
				return true
			var k := _key(nx[0], nx[1], nx[2], nx[3], nx[4], nx[5])
			if not seen.has(k):
				seen[k] = true
				queue.append(nx)
	return false


## 空中の (c, r) から真下へ 1 マス進んだ先。抜けたら [null]、行けなければ空。
static func _fall(g: Grid, c: int, r: int, k: int, d: int, mask: int) -> Array:
	if r + 1 >= ROWS:
		return [null]
	var below := g.ch(c, r + 1)
	if below in "#x-":
		return [[c, r, true, 0, d, mask]]
	if below == "*":
		return []  # 痛い道は使わない
	var e := g.enemy(c, r + 1, mask)
	if not e.is_empty():
		if e[1] == "jelly":  # 高く跳ねる(跳ぶのと同じ形で、高さと横は jelly の値)
			return _jumps(g, c, r, g.jelly, d, mask)
		if not Kinds.SOFT[e[1]]:
			return []  # とげ・砲台の上へは落ちない
		return [[c, r, false, B.WALK_DRIFT_ROWS, mini(d + 1, B.DIVE_MAX), mask | (1 << e[0])]]  # 踏んで倒す(跳ね返りは数えない)
	return [[c, r + 1, false, mini(k + 1, B.WALK_DRIFT_ROWS), d, mask]]


## (c, r) から真上へ h マス上がってから横へ最大 reach.x マス(途中は全部入れるマス)。着いた所は空中。
static func _jumps(g: Grid, c: int, r: int, reach: Vector2i, d: int, mask: int) -> Array:
	var out: Array = []
	for h in range(1, reach.y + 1):
		if g.blocked(c, r - h, mask):
			break
		out.append([c, r - h, false, B.WALK_DRIFT_ROWS, d, mask])
		for dir: int in [-1, 1]:
			for s in range(1, reach.x + 1):
				if g.blocked(c + dir * s, r - h, mask):
					break
				out.append([c + dir * s, r - h, false, B.WALK_DRIFT_ROWS, d, mask])
	return out


static func _next(g: Grid, s: Array) -> Array:
	var c: int = s[0]
	var r: int = s[1]
	var stand: bool = s[2]
	var k: int = s[3]
	var d: int = s[4]
	var mask: int = s[5]
	var out: Array = []
	if stand:
		for dir: int in [-1, 1]:  # 歩く(落ち先がとげの床なら行かない)
			var nc := c + dir
			if g.blocked(nc, r, mask) or g.ch(nc, r + 1) == "*":
				continue
			out.append([nc, r, g.ch(nc, r + 1) in "#x-", B.WALK_DRIFT_ROWS, d, mask])
		out.append_array(_jumps(g, c, r, g.jump, d, mask))
		return out
	out.append_array(_fall(g, c, r, k, d, mask))
	if k >= B.WALK_DRIFT_ROWS:  # 横へ 1 マス寄る
		for dir: int in [-1, 1]:
			if not g.blocked(c + dir, r, mask):
				out.append([c + dir, r, false, 0, d, mask])
	if d > 0:  # 急降下: まっすぐ下へ。触れた敵を倒し(jelly は素通り)、壊せる床を割り、壁か足場で止まる
		var m := mask
		var rr := r + 1
		while true:
			if rr >= ROWS:
				out.append(null)
				break
			var ch := g.ch(c, rr)
			if ch in "#-":
				out.append([c, rr - 1, true, 0, d - 1, m])
				break
			if ch == "*":
				break
			var e := g.enemy(c, rr, m)
			if not e.is_empty() and e[0] >= 0:
				m |= 1 << e[0]
			rr += 1
	return out
