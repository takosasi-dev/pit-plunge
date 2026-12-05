# 保存のテスト(§9.8・共通 §3・FR-13・FR-15): 壊れた save.json は save.broken.json に退避して新しく始まる・記録と設定は読み直しても残る・
# いつもの潜りの最速と最大連鎖・今日の潜りの日ごとの記録(直近 60 日)・区域の数が変わったら最速を取り直す・日付から種(値を固定)。
# 本物の user://save.json は触らない(user://test_save/ を使う)。写し元: knock-chain の tests/test_save.gd(コミット 7d72e4d)。
extends "res://tests/suite.gd"

const B := preload("res://core/balance.gd")
const SaveStore := preload("res://save/save_store.gd")
const DayIndex := preload("res://core/day_index.gd")
const DIR := "user://test_save"


static func clean() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	for f: String in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR.path_join(f))


static func store() -> SaveStore:
	DirAccess.make_dir_recursive_absolute(DIR)
	return SaveStore.new(DIR.path_join("save.json"))


static func write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func test_broken_save_is_moved_aside() -> bool:
	clean()
	var s := store()
	write(s.path, "{ これは json ではない")
	s.load_or_new()
	ok(s.broken, "壊れていたと分かる(タイトルに 1 行出す)")
	ok(FileAccess.file_exists(s.broken_path()), "save.broken.json ができる")
	eq(FileAccess.get_file_as_string(s.broken_path()), "{ これは json ではない", "壊れた中身はそのまま退避")
	var again := store()
	again.load_or_new()
	ok(not again.broken, "新しい save.json で始まる(読み直すと壊れていない)")
	ok(int(again.normal()["best_ticks"]) == 0 and again.data["daily"].is_empty() and again.setting("shake") == "full", "中身は新しい物")
	# 形の違う物も退避する
	var good := JSON.stringify(SaveStore.fresh())
	for bad: String in ["[]", good.replace("\"version\":1", "\"version\":9"), good.replace("\"full\"", "\"very\""),
			good.replace("\"daily\":{}", "\"daily\":{\"2026-12-05\":{\"ticks\":\"x\"}}"),
			good.replace("\"keymap\":{}", "\"keymap\":{\"fly\":65}"), good.replace("\"best_combo\":0", "\"best_combo\":null")]:
		ok(bad != good, "壊した形を作れた: %s" % bad)
		clean()
		var b := store()
		write(b.path, bad)
		b.load_or_new()
		ok(b.broken and FileAccess.file_exists(b.broken_path()), "退避する: %s" % bad)
	clean()
	return true


func test_no_file_starts_fresh_without_broken() -> bool:
	clean()
	var s := store()
	s.load_or_new()
	ok(not s.broken, "無いのは壊れていない")
	eq(s.normal()["best_ticks"], 0, "最速の記録なし")
	ok(not FileAccess.file_exists(s.broken_path()), "退避しない")
	s.set_setting("flash", false)
	var text := FileAccess.get_file_as_string(s.path)
	ok(text.begins_with("{\n\t\"version\": 1"), "書いた save.json の先頭が version(共通 §3): %s" % text.left(30))
	return true


func test_normal_records_and_settings_persist() -> bool:
	clean()
	var s := store()
	s.load_or_new()
	eq(s.record_dive("normal", "", 5000, 40, 4, 1), {"time": true, "combo": true}, "初めての底")
	eq(s.record_dive("normal", "", 6000, 10, 7, 1), {"time": false, "combo": true}, "遅いが連鎖は伸びた")
	eq(s.record_dive("normal", "", 4000, 10, 2, 1), {"time": true, "combo": false}, "速い")
	s.set_setting("shake", "half")
	s.set_setting("flash", false)
	s.set_key("jump", KEY_K)
	var again := store()
	again.load_or_new()
	ok(not again.broken, "読める")
	eq(int(again.normal()["best_ticks"]), 4000, "最速")
	eq(int(again.normal()["best_combo"]), 7, "最大連鎖")
	eq(again.setting("shake"), "half", "揺れ")
	eq(again.setting("flash"), false, "白い光")
	eq(int(again.keymap()["jump"]), KEY_K, "キー")
	# 区域の数が変わった(Phase 4 で区域が増えた)ら、最速は取り直す。最大連鎖は残す
	eq(again.record_dive("normal", "", 9000, 0, 1, 4), {"time": true, "combo": false}, "区域が増えた潜りの時間は新しく")
	eq(int(again.normal()["best_ticks"]), 9000, "取り直した最速")
	eq(int(again.normal()["best_combo"]), 7, "最大連鎖は残る")
	again.reset_keys()
	eq(again.keymap(), {}, "キーを初めに戻す")
	clean()
	return true


func test_daily_records_per_day_keep_60() -> bool:
	clean()
	var s := store()
	s.load_or_new()
	eq(s.record_dive("daily", "2026-12-05", 5000, 30, 3, 1), {"time": true, "combo": true}, "その日の初めて")
	eq(s.record_dive("daily", "2026-12-05", 6000, 50, 2, 1), {"time": false, "combo": false}, "2 回目")
	var r := s.daily("2026-12-05")
	eq([int(r["ticks"]), int(r["gems"]), int(r["combo"])], [5000, 50, 3], "時間は短い方・宝石と連鎖は多い方")
	eq(s.normal()["best_ticks"], 0, "今日の潜りはいつもの記録に入らない")
	for i in B.DAILY_KEEP_DAYS + 5:  # 2027-01-01 から 65 日
		var t := Time.get_unix_time_from_datetime_string("2027-01-01T00:00:00") + i * 86400
		var d := Time.get_datetime_dict_from_unix_time(t)
		s.record_dive("daily", DayIndex.key_of(d["year"], d["month"], d["day"]), 3000 + i, 1, 1, 1)
	var again := store()
	again.load_or_new()
	eq(again.data["daily"].size(), B.DAILY_KEEP_DAYS, "直近 %d 日だけ残る" % B.DAILY_KEEP_DAYS)
	ok(again.daily("2026-12-05").is_empty(), "古い日は消える")
	ok(not again.daily("2027-03-06").is_empty(), "新しい日は残る")
	clean()
	return true


func test_day_index_seed_is_fixed() -> bool:
	eq(DayIndex.key_of(2026, 12, 5), "2026-12-05", "鍵の形")
	eq(DayIndex.seed_of(2026, 12, 5), DayIndex.seed_of(2026, 12, 5), "同じ日は同じ種")
	ok(DayIndex.seed_of(2026, 12, 5) != DayIndex.seed_of(2026, 12, 6), "隣の日は違う種")
	ok(DayIndex.seed_of(2026, 12, 31) != DayIndex.seed_of(2027, 1, 1), "年をまたいでも違う")
	# 値を固定する(変えると、過去の日の穴が変わり、友達と比べられなくなる)
	eq(DayIndex.seed_of(2026, 12, 5), 113175711, "2026-12-05 の種")
	var seen := {}
	for m in range(1, 13):
		for d in range(1, 29):
			seen[DayIndex.seed_of(2027, m, d)] = true
	eq(seen.size(), 12 * 28, "1 年の日で種がかぶらない")
	return true
