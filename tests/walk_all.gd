# 種ごとに区域の穴を組み立て、底まで通れるかを確かめる(§9.10・AC-6・INV-3・INV-4)。
# 区画ごとの「上の口から下の口まで通れるか」(core/walk.gd)は 1 枚に 1 回だけ調べ、種ごとには 組み立て・つなぎ目の口の重なり・選んだ区画が全部通れるか を見る。
# 実行: python tools/gd.py run res://tests/walk_all.gd --seeds 1-500(test_walk.gd も同じ関数を呼ぶ)。最後に「WALK_ALL_OK 種の数」。
extends SceneTree

const B := preload("res://core/balance.gd")
const Rng := preload("res://core/rng.gd")
const Shaft := preload("res://core/shaft.gd")
const ChunkStore := preload("res://core/chunk_store.gd")
const Walk := preload("res://core/walk.gd")


## 区域の区画を読み、1 枚ずつ通れるかを調べる。{chunks: [通った物], errors: [理由]}。
static func checked_area(area: int) -> Dictionary:
	var loaded := ChunkStore.load_area(area)
	var errors: Array = loaded["errors"].duplicate()
	var ok_chunks: Array = []
	for c: Dictionary in loaded["chunks"]:
		var e := Walk.check(c)
		errors.append_array(e)
		if e.is_empty():
			ok_chunks.append(c)
	return {"chunks": ok_chunks, "errors": errors}


## 種 from〜to の穴を組み立てて確かめる。理由の列(空なら全部通る)。
static func run_seeds(area: int, from: int, to: int) -> Array:
	var checked := checked_area(area)
	var errors: Array = checked["errors"].duplicate()
	var passable := {}
	for c: Dictionary in checked["chunks"]:
		passable[c["name"]] = true
	var def := ChunkStore.area_def(area)
	var open: Array = def["open"]
	for s in range(from, to + 1):
		var built := Shaft.build(def, ChunkStore.load_area(area)["chunks"], Rng.new(s))
		if built["rows"].is_empty():
			errors.append("種 %d: 組み立てられない %s" % [s, built["errors"]])
			continue
		for n: String in built["names"]:
			if not passable.has(n):
				errors.append("種 %d: 通れない区画 %s を並べた(INV-3)" % [s, n])
		var rows: PackedStringArray = built["rows"]
		for k in range(1, built["names"].size()):
			var above := rows[k * B.CHUNK_ROWS - 1]
			var below := rows[k * B.CHUNK_ROWS]
			for c in range(int(open[0]), int(open[1]) + 1):
				if above[c] != "." or below[c] != ".":
					errors.append("種 %d: つなぎ目 %d の %d 列目が開いていない(INV-4)" % [s, k, c])
	return errors


func _initialize() -> void:
	var from := 1
	var to := 500
	var args := Array(OS.get_cmdline_user_args())
	var i := args.find("--seeds")
	if i >= 0 and i + 1 < args.size():
		var p: PackedStringArray = args[i + 1].split("-")
		from = p[0].to_int()
		to = p[1].to_int() if p.size() > 1 else from
	var errors := run_seeds(1, from, to)
	for e: String in errors:
		print("NG ", e)
	if errors.is_empty():
		print("WALK_ALL_OK %d" % (to - from + 1))
	quit(0 if errors.is_empty() else 1)
