# 区画を並べて 1 区域の穴を作る(§9.5・D-5)。fixed_index の区画をその番目に置き、残りを候補(pool)から種で重ならないように選ぶ。
# 候補が足りなければ組み立てずに理由を返す(§10。ui がタイトルの代わりに出す)。同じ種なら同じ並び(INV-1)。
# 敵の位置はマスの下の真ん中(箱の下の真ん中)。区画 1(区域 1 の fixed_index 0)の敵は gentle(D-4・§1 の表)。
extends RefCounted

const B := preload("res://core/balance.gd")
const Rng := preload("res://core/rng.gd")


static func _fail(reason: String) -> Dictionary:
	return {"rows": PackedStringArray(), "enemies": [], "names": [], "errors": [reason] if reason != "" else []}


## chunks は検査を通った区画。{rows: PackedStringArray, enemies: [{kind, pos, gentle, chunk}], names: [区画の名前], errors: [理由], start}。
static func build(def: Dictionary, chunks: Array, rng: Rng) -> Dictionary:
	if def.is_empty():  # areas.json を読めない(理由は chunk_store が errors に入れている)
		return _fail("")
	var area := int(def["area"])
	var count := int(def["count"])
	var by_name := {}
	for c: Dictionary in chunks:
		by_name[c["name"]] = c
	var order: Array = []
	order.resize(count)
	for c: Dictionary in chunks:
		var fi: Variant = c.get("fixed_index")
		if fi != null and int(fi) < count:
			order[int(fi)] = c
	var errors: Array = []
	var pool: Array = []
	for n: String in def["pool"]:
		if not by_name.has(n):
			errors.append("区域 %d: 候補の区画 %s が無いか、検査で落ちた" % [area, n])
		elif by_name[n].get("fixed_index") == null and not pool.has(by_name[n]):
			pool.append(by_name[n])
	var empty := order.count(null)
	if pool.size() < empty:
		return _fail("区域 %d: 候補の区画が %d 枚で、空きの %d 枚に足りない" % [area, pool.size(), empty])
	for i in pool.size() - 1:  # 種で並べ替えて前から使う(Fisher-Yates)
		var j := i + rng.range_int(pool.size() - i)
		var tmp: Variant = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	var k := 0
	for i in count:
		if order[i] == null:
			order[i] = pool[k]
			k += 1
	var built := assemble(order)
	built["errors"] = errors
	return built


## 区画をこの順に上から積む(テストは作り物の区画をここへ渡す)。
static func assemble(order: Array) -> Dictionary:
	var rows := PackedStringArray()
	var enemies: Array = []
	var names: Array = []
	var t := float(B.TILE_PX)
	for i in order.size():
		var doc: Dictionary = order[i]
		var gentle := int(doc.get("area", 0)) == 1 and doc.get("fixed_index") != null and int(doc["fixed_index"]) == 0
		for en: Dictionary in doc["enemies"]:
			var c := int(en["cell"][0])
			var r := int(en["cell"][1]) + i * B.CHUNK_ROWS
			enemies.append({"kind": en["kind"], "pos": Vector2((c + 0.5) * t, (r + 1) * t), "gentle": gentle, "chunk": i})
		rows.append_array(PackedStringArray(doc["rows"]))
		names.append(doc.get("name", "?"))
	# ロボは最初の区画の上の口の真ん中から落ちてくる(足元を 1 行目の下に置く)
	var start := Vector2.ZERO
	if not order.is_empty():
		var open: Array = order[0]["top_open"]
		start = Vector2((int(open[0]) + int(open[1]) + 1) * t / 2.0, t)
	return {"rows": rows, "enemies": enemies, "names": names, "errors": [], "start": start}
