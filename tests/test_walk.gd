# 通れるかの検査(core/walk.gd・tests/walk_all.gd)。AC-2・AC-6・INV-3・INV-4。落ちるはずの区画が落ちることも見る。
extends "res://tests/suite.gd"

const B := preload("res://core/balance.gd")
const Walk := preload("res://core/walk.gd")
const WalkAll := preload("res://tests/walk_all.gd")
const T := preload("res://tests/test_robot.gd")


## 上下の口だけ開いた箱(口の範囲 4〜9)。extra で行を差し替える。
static func box(extra: Dictionary, enemies: Array = []) -> Dictionary:
	var rows: Array = []
	for r in B.CHUNK_ROWS:
		rows.append(extra.get(r, "####......####" if r == 0 or r == B.CHUNK_ROWS - 1 else "#............#"))
	return T.chunk(enemies, rows)


func test_shipped_chunks_pass() -> bool:
	var r := WalkAll.checked_area(1)
	eq(r["errors"], [], "同梱の全区画が検査を通る(AC-2・INV-3)")
	return true


func test_ac6_walk_all_seeds_1_500() -> bool:
	eq(WalkAll.run_seeds(1, 1, 500), [], "種 1〜500 の穴が全部底まで通れる(AC-6・INV-3・INV-4)")
	return true


func test_open_box_passes() -> bool:
	eq(Walk.check(box({})), [], "何も無い箱は通れる")
	eq(Walk.check(box({8: "#....----....#"})), [], "足場は下から抜けられ、端から落ちられる")
	return true


func test_must_fail_cases() -> bool:
	ok(not Walk.check(box({9: "##############"})).is_empty(), "全幅の壁は通れない")
	ok(not Walk.check(box({9: "#xxxxxxxxxxxx#"})).is_empty(), "全幅の壊せる床は、急降下が溜まらなければ通れない")
	ok(not Walk.check(box({9: "#xxxxxxxxxxxx#"}, [["jelly", 6, 4]])).is_empty(), "jelly では溜まらない")
	ok(not Walk.check(box({9: "#xxxxxxxxxxxx#"}, [["urchin", 6, 8]])).is_empty(), "とげの敵では溜まらない")
	ok(not Walk.check(box({9: "#*##########*#"})).is_empty(), "とげの床の隙間しか無ければ通れない")
	ok(not Walk.check(box({5: "######..######"}, [["urchin", 6, 5], ["urchin", 7, 5]])).is_empty(), "とげの敵の蓋は、溜まりが無ければ通れない")
	return true


func test_dive_charge_inside_chunk_opens_way() -> bool:
	# 壊せる床の上に踏める敵が居れば、踏んで溜めて急降下で割れる(INV-3)
	eq(Walk.check(box({9: "#xxxxxxxxxxxx#"}, [["blob", 6, 8]])), [], "壊せる床の上の blob")
	eq(Walk.check(box({5: "######..######"}, [["urchin", 6, 5], ["urchin", 7, 5], ["bat", 2, 2]])), [], "とげの敵の蓋の上の bat")
	eq(Walk.check(box({9: "#xxxxxxxxxxxx#"}, [["shell", 6, 8]])), [], "shell も 2 回踏めば倒れて溜まる")
	return true
