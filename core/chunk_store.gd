# 区画(data/chunks/<区域>/<名前>.json)と区域の並べ方(data/areas.json)の読み込みと検査(§9.5)。
# 検査で落ちた区画は候補から外し、理由を返す(§10)。並べるのは shaft.gd。
# Phase 1 で通すマスは「#」「.」、敵は blob・urchin だけ(足場・壊せる床・とげの床・ほかの敵は Phase 2 で足す)。
extends RefCounted

const B := preload("res://core/balance.gd")
const Kinds := preload("res://core/enemy_kinds.gd")
const DIR := "res://data/chunks"
const AREAS := "res://data/areas.json"
const TILES_NOW := "#."
const TILES_LATER := "-x*"  # §9.5 にあるが Phase 2 で作る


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
			if ch in TILES_LATER:
				e.append("%s: %d 行目のマス「%s」はまだ無い(Phase 2)" % [name, r, ch])
			elif not ch in TILES_NOW:
				e.append("%s: %d 行目に知らないマス「%s」" % [name, r, ch])
	if not e.is_empty():
		return e
	# 口(INV-4): 全区画で同じ範囲。範囲のマスは上の行も下の行も壁でない
	for key: String in ["top_open", "bottom_open"]:
		if not _pair(doc.get(key)) or Array(doc[key]).map(func(x: Variant) -> int: return int(x)) != Array(def["open"]).map(func(x: Variant) -> int: return int(x)):
			e.append("%s: %s が区域の口 %s と違う" % [name, key, def["open"]])
			continue
		var row: String = rows[0] if key == "top_open" else rows[B.CHUNK_ROWS - 1]
		for c in range(int(doc[key][0]), int(doc[key][1]) + 1):
			if row[c] == "#":
				e.append("%s: %s の %d 列目が壁" % [name, key, c])
				break
	var enemies: Variant = doc.get("enemies")
	if typeof(enemies) != TYPE_ARRAY:
		e.append("%s: enemies が無い" % name)
		return e
	for i in enemies.size():
		var en: Variant = enemies[i]
		if typeof(en) != TYPE_DICTIONARY or not _pair(en.get("cell")):
			e.append("%s: 敵 %d の形が違う" % [name, i])
			continue
		if not Kinds.SOFT.has(en.get("kind")):
			e.append("%s: 敵 %d の種類 %s はまだ無い" % [name, i, en.get("kind")])
			continue
		var c := int(en["cell"][0])
		var r := int(en["cell"][1])
		if c < 0 or c >= B.CHUNK_COLS or r < 0 or r >= B.CHUNK_ROWS or rows[r][c] != ".":
			e.append("%s: 敵 %d の位置 [%d, %d] が空のマスでない" % [name, i, c, r])
			continue
		# 歩く敵は床の上に置く(落ちない。区画の外へ出ない)
		if Kinds.WALKS[en["kind"]] and (r + 1 >= B.CHUNK_ROWS or rows[r + 1][c] != "#"):
			e.append("%s: 敵 %d(%s)の下が壁でない" % [name, i, en["kind"]])
	return e
