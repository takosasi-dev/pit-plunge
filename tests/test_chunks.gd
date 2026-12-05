# 区画と並べ方の検査(§9.5・§10・AC-2・INV-4・INV-6)と、区域 1 の最初の 3 区画が §1 の表のとおりか。
# 候補から種で並べる(D-5)。「上の口から下の口まで通れるか」は test_walk.gd(core/walk.gd)。
extends "res://tests/suite.gd"

const Rng := preload("res://core/rng.gd")
const B := preload("res://core/balance.gd")
const ChunkStore := preload("res://core/chunk_store.gd")
const Shaft := preload("res://core/shaft.gd")
const World := preload("res://core/world.gd")


func test_area1_chunks_valid() -> bool:
	var loaded := ChunkStore.load_area(1)
	eq(loaded["errors"], [], "同梱の区画が検査を通る(AC-2)")
	var def := ChunkStore.area_def(1)
	eq(loaded["chunks"].size(), 3 + def["pool"].size(), "固定の 3 枚と候補")
	var w := World.new(42)
	eq(w.errors, [], "区域 1 を組み立てた")
	eq(w.names.size(), int(def["count"]), "count 枚を並べる")
	eq(w.names.slice(0, 3), ["a1_first", "a1_chain", "a1_spike"], "固定の 3 枚が頭にこの順(D-5)")
	eq(w.tiles.rows.size(), int(def["count"]) * B.CHUNK_ROWS, "穴の行の数")
	return true


func test_ac9_pool_is_one_and_half_count() -> bool:
	# AC-9: 候補の区画(pool。固定の区画は数えない)が count の 1.5 倍以上。区域 1 は count 12(§1 の中期)
	var def := ChunkStore.area_def(1)
	eq(int(def["count"]), 12, "区域 1 は 12 区画")
	ok(def["pool"].size() * 2 >= int(def["count"]) * 3, "候補 %d 枚 >= count %d × 1.5" % [def["pool"].size(), int(def["count"])])
	var names := {}
	for n: String in def["pool"]:
		names[n] = true
	eq(names.size(), def["pool"].size(), "候補に同じ名前が無い")
	# 種で選ぶので、どの候補も出ることがある(1〜200 の種で全部 1 回は出る)
	var seen := {}
	for s in range(1, 201):
		for n: String in World.new(s).names:
			seen[n] = true
	ok(def["pool"].all(func(n: String) -> bool: return seen.has(n)), "どの候補も並ぶ")
	return true


func test_inv4_openings_line_up() -> bool:
	var w := World.new(42)
	var def := ChunkStore.area_def(1)
	for k in range(1, w.names.size()):
		var above: String = w.tiles.rows[k * B.CHUNK_ROWS - 1]
		var below: String = w.tiles.rows[k * B.CHUNK_ROWS]
		for c in range(int(def["open"][0]), int(def["open"][1]) + 1):
			ok(above[c] == "." and below[c] == ".", "つなぎ目 %d の %d 列目が開いている(INV-4)" % [k, c])
	return true


func test_section1_table() -> bool:
	# §1 の表: 区画 1 は柔らかい敵だけで動かず痛くない、区画 2 は踏める敵が縦に並ぶ(3 体以上)、区画 3 にとげの敵
	var w := World.new(42)
	var by_chunk: Array = []
	for i in w.names.size():
		by_chunk.append([])
	for e in w.enemies:
		by_chunk[e.chunk].append(e)
	ok(by_chunk[0].all(func(e: Variant) -> bool: return e.kind == "blob" and e.gentle), "区画 1 は blob だけで gentle")
	ok(by_chunk[1].filter(func(e: Variant) -> bool: return e.kind == "blob").size() >= 3, "区画 2 に blob が 3 体以上")
	ok(not by_chunk[1].any(func(e: Variant) -> bool: return e.gentle), "区画 2 から決まりが効く(D-4)")
	ok(by_chunk[2].any(func(e: Variant) -> bool: return e.kind == "urchin"), "区画 3 にとげの敵")
	return true


func test_validate_rejects_bad_chunks() -> bool:
	var def := ChunkStore.area_def(1)
	var good: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/chunks/1/a1_first.json"))
	eq(ChunkStore.validate(good, def), [], "元の区画は通る")
	var cases := {
		"version": func(d: Dictionary) -> void: d["version"] = 2,
		"area": func(d: Dictionary) -> void: d["area"] = 2,
		"rows_count": func(d: Dictionary) -> void: d["rows"].pop_back(),
		"row_width": func(d: Dictionary) -> void: d["rows"][3] = "#...#",
		"unknown_tile": func(d: Dictionary) -> void: d["rows"][3] = "#.....?......#",
		"spike_under_break": func(d: Dictionary) -> void:
			d["rows"][2] = "#.....x......#"
			d["rows"][5] = "#.....*......#",
		"top_row_gap": func(d: Dictionary) -> void: d["rows"][0] = "###.......####",
		"bottom_row_floor": func(d: Dictionary) -> void: d["rows"][17] = "####..-...####",
		"turret_no_wall": func(d: Dictionary) -> void: d["enemies"][0] = {"kind": "turret", "cell": [6, 3]},
		"bat_in_wall": func(d: Dictionary) -> void: d["enemies"][0] = {"kind": "bat", "cell": [2, 6]},
		"bat_off_edge": func(d: Dictionary) -> void: d["enemies"][0] = {"kind": "bat", "cell": [6, 17]},
		"walker_on_spike": func(d: Dictionary) -> void:
			d["rows"][4] = "#.....*......#"
			d["enemies"][0] = {"kind": "shell", "cell": [6, 3]},
		"open_range": func(d: Dictionary) -> void: d["top_open"] = [3, 9],
		"open_blocked": func(d: Dictionary) -> void: d["rows"][17] = "####.#....####",
		"enemy_kind": func(d: Dictionary) -> void: d["enemies"][0]["kind"] = "dragon",
		"enemy_in_wall": func(d: Dictionary) -> void: d["enemies"][0]["cell"] = [0, 5],
		"enemy_outside": func(d: Dictionary) -> void: d["enemies"][0]["cell"] = [20, 5],
		"blob_in_air": func(d: Dictionary) -> void: d["enemies"][0]["cell"] = [6, 3],
		"fixed_index": func(d: Dictionary) -> void: d["fixed_index"] = "one",
		"no_enemies": func(d: Dictionary) -> void: d.erase("enemies"),
	}
	for key: String in cases:
		var d: Dictionary = good.duplicate(true)
		cases[key].call(d)
		ok(not ChunkStore.validate(d, def).is_empty(), "%s の壊れた区画を落とす" % key)
	return true


func test_validate_accepts_phase2_things() -> bool:
	var def := ChunkStore.area_def(1)
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/chunks/1/a1_first.json"))
	d["rows"][3] = "#...--..xx*..#"
	d["enemies"] = [{"kind": "shell", "cell": [4, 2]}, {"kind": "turret", "cell": [1, 10]}, {"kind": "bat", "cell": [6, 9]},
		{"kind": "jelly", "cell": [2, 9]}, {"kind": "blob", "cell": [8, 2]}]
	eq(ChunkStore.validate(d, def), [], "足場・壊せる床・とげの床・shell・turret・bat・jelly を置いた区画は通る")
	return true


## 候補だけの作り物の区画 n 枚(名前 p0, p1, ...)と、固定の 3 枚。
static func _pool_chunks(n: int) -> Array:
	var out: Array = ChunkStore.load_area(1)["chunks"].filter(func(c: Dictionary) -> bool: return c.get("fixed_index") != null)
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/chunks/1/a1_chain.json"))
	for i in n:
		var d := base.duplicate(true)
		d["name"] = "p%d" % i
		d["fixed_index"] = null
		out.append(d)
	return out


func test_shaft_picks_pool_by_seed() -> bool:
	var chunks := _pool_chunks(6)
	var def := {"area": 1, "count": 7, "open": [4, 9], "pool": ["p0", "p1", "p2", "p3", "p4", "p5"]}
	var seen := {}
	for s in range(1, 41):
		var a := Shaft.build(def, chunks, Rng.new(s))
		var b := Shaft.build(def, chunks, Rng.new(s))
		eq(a["names"], b["names"], "同じ種なら同じ並び(D-5・INV-1)")
		eq(a["names"].slice(0, 3), ["a1_first", "a1_chain", "a1_spike"], "固定の 3 枚はその番目")
		var rest: Array = a["names"].slice(3)
		eq(rest.size(), 4, "残りは候補から")
		var uniq := {}
		for n: String in rest:
			uniq[n] = true
		eq(uniq.size(), 4, "候補は重ならない")
		seen[str(rest)] = true
		eq(a["rows"].size(), 7 * B.CHUNK_ROWS, "穴の行の数")
	ok(seen.size() > 10, "種で並びが変わる(40 の種で %d 通り)" % seen.size())
	return true


func test_shaft_needs_enough_pool() -> bool:
	var def := {"area": 1, "count": 7, "open": [4, 9], "pool": ["p0", "p1", "p9"]}
	var built := Shaft.build(def, _pool_chunks(2), Rng.new(1))
	ok(built["rows"].is_empty(), "候補が空きに足りなければ組み立てない(§10)")
	ok(built["errors"].any(func(e: String) -> bool: return "足りない" in e), "理由を返す")
	var def2 := {"area": 1, "count": 4, "open": [4, 9], "pool": ["p0", "p9"]}
	var ok_built := Shaft.build(def2, _pool_chunks(2), Rng.new(1))
	ok(ok_built["errors"].any(func(e: String) -> bool: return "p9" in e), "無い候補の名前は理由に出す")
	eq(ok_built["names"].size(), 4, "足りていれば組み立てる")
	return true


func test_inv6_numbers_only_in_balance() -> bool:
	# core の数値の定数は balance.gd だけ(INV-6)。ほかの core のファイルに「const 名前 := 数」が無い
	var re := RegEx.create_from_string("(?m)^const \\w+ := -?[0-9]")
	for f: String in DirAccess.get_files_at("res://core"):
		if not f.ends_with(".gd") or f == "balance.gd":
			continue
		var text := FileAccess.get_file_as_string("res://core".path_join(f))
		ok(re.search(text) == null, "core/%s に数の定数がある" % f)
	return true
