# 区画を並べて 1 区域の穴を作る(§9.5・D-5)。fixed_index の区画をその順に置く。
# Phase 1 は区域 1 の固定の 3 枚だけ(areas.json の count も 3)。候補(pool)から種で選んで足すのは Phase 2。
# 敵の位置はマスの下の真ん中(箱の下の真ん中)。区画 1(区域 1 の fixed_index 0)の敵は gentle(D-4・§1 の表)。
extends RefCounted

const B := preload("res://core/balance.gd")
const Rng := preload("res://core/rng.gd")


## {rows: PackedStringArray, enemies: [{kind, pos, gentle, chunk}], names: [区画の名前], errors: [理由]}。
static func build(def: Dictionary, chunks: Array, _rng: Rng) -> Dictionary:
	if def.is_empty():  # areas.json を読めない(理由は chunk_store が errors に入れている)
		return {"rows": PackedStringArray(), "enemies": [], "names": [], "errors": []}
	var fixed := chunks.filter(func(c: Dictionary) -> bool: return c.get("fixed_index") != null)
	fixed.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["fixed_index"]) < int(b["fixed_index"]))
	var count := int(def["count"])
	if fixed.size() < count:
		return {"rows": PackedStringArray(), "enemies": [], "names": [], "errors": ["区域 %d: 固定の区画が %d 枚で count %d に足りない(候補から並べるのは Phase 2)" % [int(def["area"]), fixed.size(), count]]}
	return assemble(fixed.slice(0, count))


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
