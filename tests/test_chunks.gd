# 区画と並べ方の検査(§9.5・§10・AC-2・INV-4・INV-6)と、区域 1 の最初の 3 区画が §1 の表のとおりか。
# 「上の口から下の口まで通れるか」の検査(walk_all)は Phase 2。Phase 1 は記録の再生(test_replay.gd)で 3 枚を通す。
extends "res://tests/suite.gd"

const B := preload("res://core/balance.gd")
const ChunkStore := preload("res://core/chunk_store.gd")
const Shaft := preload("res://core/shaft.gd")
const World := preload("res://core/world.gd")


func test_area1_chunks_valid() -> bool:
	var loaded := ChunkStore.load_area(1)
	eq(loaded["errors"], [], "同梱の区画が検査を通る(AC-2)")
	eq(loaded["chunks"].size(), 3, "Phase 1 の区画は 3 枚")
	var w := World.new(42)
	eq(w.errors, [], "区域 1 を組み立てた")
	eq(w.names, ["a1_first", "a1_chain", "a1_spike"], "固定の 3 枚がこの順(D-5)")
	eq(w.tiles.rows.size(), 3 * B.CHUNK_ROWS, "穴の行の数")
	return true


func test_inv4_openings_line_up() -> bool:
	var w := World.new(42)
	var def := ChunkStore.area_def(1)
	for k in range(1, w.names.size()):
		var above: String = w.tiles.rows[k * B.CHUNK_ROWS - 1]
		var below: String = w.tiles.rows[k * B.CHUNK_ROWS]
		for c in range(int(def["open"][0]), int(def["open"][1]) + 1):
			ok(above[c] != "#" and below[c] != "#", "つなぎ目 %d の %d 列目が開いている(INV-4)" % [k, c])
	return true


func test_section1_table() -> bool:
	# §1 の表: 区画 1 は柔らかい敵だけで動かず痛くない、区画 2 は踏める敵が縦に並ぶ(3 体以上)、区画 3 にとげの敵
	var w := World.new(42)
	var by_chunk := [[], [], []]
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
		"later_tile": func(d: Dictionary) -> void: d["rows"][3] = "#.....--.....#",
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


func test_shaft_needs_enough_fixed() -> bool:
	var def := {"area": 1, "count": 4, "open": [4, 9], "pool": []}
	var built := Shaft.build(def, ChunkStore.load_area(1)["chunks"], null)
	ok(not built["errors"].is_empty(), "固定の区画が count に足りなければ理由を返す(§10)")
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
