# 同梱の区画を全部検査する(§9.5・AC-2): 形(chunk_store.validate)と、上の口から下の口まで通れるか(core/walk.gd)。区画を作る時の道具。
# 実行: python tools/gd.py run res://tools/check_chunks.gd。通った区画の名前と落ちた理由を出し、最後に「CHECK_CHUNKS_OK 枚数」。
extends SceneTree

const WalkAll := preload("res://tests/walk_all.gd")


func _initialize() -> void:
	var r := WalkAll.checked_area(1)
	for c: Dictionary in r["chunks"]:
		print("OK ", c["name"])
	for e: String in r["errors"]:
		print("NG ", e)
	if r["errors"].is_empty():
		print("CHECK_CHUNKS_OK %d" % r["chunks"].size())
	quit(0 if r["errors"].is_empty() else 1)
