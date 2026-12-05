# 区画(data/chunks/<区域>/<名前>.json)と区域の並べ方(data/areas.json)の読み込みと検査(§9.5)。
# 検査で落ちた区画は候補から外し、理由を返す(§10)。並べるのは shaft.gd。
# ここは形の検査(行・文字・口・敵の置き場所・壊せる床の下)。上の口から下の口まで通れるかは core/walk.gd(tests/walk_all.gd が回す)。
extends RefCounted

const B := preload("res://core/balance.gd")
const Kinds := preload("res://core/enemy_kinds.gd")
const DIR := "res://data/chunks"
const AREAS := "res://data/areas.json"
const TILES := "#.-x*"  # 壁・空・足場・壊せる床・とげの床(§9.5)


static func _json(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


## 区域の決まり {area, count, open, pool}。読めなければ空。
static func area_def(area: int) -> Dictionary:
	var doc: Variant = _json(AREAS)
	if typeof(doc) != TYPE_DICTIONARY or int(doc.get("version", 0)) != 1:
		return {}
	for a: Dictionary in doc["areas"]:
		if int(a["area"]) == area:
			return a
	return {}


## 区域の全区画を読み、検査する。{chunks: [通った物], errors: [理由]}。
static func load_area(area: int) -> Dictionary:
	var def := area_def(area)
	if def.is_empty():
		return {"chunks": [], "errors": ["data/areas.json に区域 %d が無い" % area]}
	var folder := DIR.path_join(str(area))
	var files := Array(DirAccess.get_files_at(folder)).filter(func(f: String) -> bool: return f.ends_with(".json"))
	files.sort()
	var chunks: Array = []
	var errors: Array = []
	for f: String in files:
		var doc: Variant = _json(folder.path_join(f))
		if typeof(doc) != TYPE_DICTIONARY:
			errors.append("%s: json として読めない" % f)
			continue
		var e := validate(doc, def)
		if doc.get("name") != f.get_basename():
			e.append("%s: name がファイルの名前と違う" % f)
		if e.is_empty():
			chunks.append(doc)
		else:
			errors.append_array(e)
	return {"chunks": chunks, "errors": errors}


static func _pair(v: Variant) -> bool:
	return typeof(v) == TYPE_ARRAY and v.size() == 2 and v.all(func(x: Variant) -> bool: return typeof(x) == TYPE_FLOAT or typeof(x) == TYPE_INT)


## 1 枚の検査(§9.5)。理由の列を返す(空なら通った)。
static func validate(doc: Dictionary, def: Dictionary) -> Array:
	var e: Array = []
	var name := str(doc.get("name", "?"))
	if int(doc.get("version", 0)) != 1:
		e.append("%s: version が 1 でない" % name)
	if int(doc.get("area", 0)) != int(def["area"]):
		e.append("%s: area が %d でない" % [name, int(def["area"])])
	var fi: Variant = doc.get("fixed_index")
	if fi != null and (typeof(fi) not in [TYPE_INT, TYPE_FLOAT] or int(fi) < 0):
		e.append("%s: fixed_index が null か 0 以上の数でない" % name)
	var rows: Variant = doc.get("rows")
	if typeof(rows) != TYPE_ARRAY or rows.size() != B.CHUNK_ROWS:
		e.append("%s: rows が %d 行でない" % [name, B.CHUNK_ROWS])
		return e
	for r in rows.size():
		var row: Variant = rows[r]
		if typeof(row) != TYPE_STRING or row.length() != B.CHUNK_COLS:
			e.append("%s: %d 行目が %d 文字でない" % [name, r, B.CHUNK_COLS])
			return e
		for ch: String in row:
			if not ch in TILES:
				e.append("%s: %d 行目に知らないマス「%s」" % [name, r, ch])
	if not e.is_empty():
		return e
	# 口(INV-4): 全区画で同じ範囲。一番上と一番下の行は、範囲の中が空・外が壁(つなぎ目に段差や隙間を作らない)
	for key: String in ["top_open", "bottom_open"]:
		if not _pair(doc.get(key)) or Array(doc[key]).map(func(x: Variant) -> int: return int(x)) != Array(def["open"]).map(func(x: Variant) -> int: return int(x)):
			e.append("%s: %s が区域の口 %s と違う" % [name, key, def["open"]])
			continue
		var row: String = rows[0] if key == "top_open" else rows[B.CHUNK_ROWS - 1]
		for c in B.CHUNK_COLS:
			var inside := c >= int(doc[key][0]) and c <= int(doc[key][1])
			if row[c] != ("." if inside else "#"):
				e.append("%s: %s の行の %d 列目が%s" % [name, key, c, "空でない" if inside else "壁でない"])
				break
	# 壊せる床の真下 B.SPIKE_GAP マスにとげの床を置かない(§10。急降下で割った先がすぐ痛い)
	for r in rows.size():
		for c in B.CHUNK_COLS:
			if rows[r][c] == "x":
				for d in range(1, B.SPIKE_GAP + 1):
					if r + d < B.CHUNK_ROWS and rows[r + d][c] == "*":
						e.append("%s: 壊せる床 [%d, %d] の真下 %d マスにとげの床" % [name, c, r, d])
	var enemies: Variant = doc.get("enemies")
	if typeof(enemies) != TYPE_ARRAY:
		e.append("%s: enemies が無い" % name)
		return e
	for i in enemies.size():
		var en: Variant = enemies[i]
		if typeof(en) != TYPE_DICTIONARY or not _pair(en.get("cell")):
			e.append("%s: 敵 %d の形が違う" % [name, i])
			continue
		var kind: Variant = en.get("kind")
		if not Kinds.SOFT.has(kind):
			e.append("%s: 敵 %d の種類 %s は無い" % [name, i, kind])
			continue
		var c := int(en["cell"][0])
		var r := int(en["cell"][1])
		if c < 0 or c >= B.CHUNK_COLS or r < 0 or r >= B.CHUNK_ROWS or rows[r][c] != ".":
			e.append("%s: 敵 %d の位置 [%d, %d] が空のマスでない" % [name, i, c, r])
			continue
		# 歩く敵は床(壁・足場・壊せる床)の上に置く(落ちない。区画の外へ出ない)
		if Kinds.WALKS[kind] and (r + 1 >= B.CHUNK_ROWS or not rows[r + 1][c] in "#-x"):
			e.append("%s: 敵 %d(%s)の下が床でない" % [name, i, kind])
		# turret は壁の隣に置く(壁に付く。§9.7)
		if kind == "turret" and not ((c > 0 and rows[r][c - 1] == "#") or (c + 1 < B.CHUNK_COLS and rows[r][c + 1] == "#")):
			e.append("%s: 敵 %d(turret)の左右に壁が無い" % [name, i])
		# 宙の敵は、揺れても区画の外へ出ず、通れないマスに重ならない(§10)
		if B.FLOAT.has(kind):
			for cell: Vector2i in float_cells(kind, c, r):
				if cell.x < 0 or cell.x >= B.CHUNK_COLS or cell.y < 0 or cell.y >= B.CHUNK_ROWS or rows[cell.y][cell.x] in "#x*":
					e.append("%s: 敵 %d(%s)が揺れると [%d, %d] に重なる" % [name, i, kind, cell.x, cell.y])
					break
	return e


## 宙の敵を (c, r) に置いた時に、揺れの中で重なりうるマス。
static func float_cells(kind: String, c: int, r: int) -> Array:
	var t := float(B.TILE_PX)
	var s: Array = B.ENEMY_SIZE[kind]
	var f: Array = B.FLOAT[kind]
	var x0 := (c + 0.5) * t - float(f[0]) - float(s[0]) / 2
	var x1 := (c + 0.5) * t + float(f[0]) + float(s[0]) / 2
	var y0 := (r + 1) * t - float(s[1]) - float(f[1])
	var y1 := (r + 1) * t + float(f[1])
	var out: Array = []
	for rr in range(floori(y0 / t), floori((y1 - B.EPS) / t) + 1):
		for cc in range(floori(x0 / t), floori((x1 - B.EPS) / t) + 1):
			out.append(Vector2i(cc, rr))
	return out


## 区域の区画のうち、名前の順に並べた物(検査を通った物だけ)。無い名前は飛ばす(呼んだ側が数で気づく)。
static func chunks_named(area: int, names: Array) -> Array:
	var by_name := {}
	for c: Dictionary in load_area(area)["chunks"]:
		by_name[c["name"]] = c
	return names.filter(func(n: String) -> bool: return by_name.has(n)).map(func(n: String) -> Dictionary: return by_name[n])
