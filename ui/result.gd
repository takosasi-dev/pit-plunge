# 結果の画面(FR-12・FR-14): 底に着いた時の時間・宝石・最大連鎖・倒した数・種と、新記録か。「種をコピー」で種の数を文字でクリップボードへ。
# 「タイトルへ」と戻る(Esc・B)はタイトルへ。出た直後の決定は受けない(踏むボタンの連打で飛ばない)。
extends "res://ui/screen.gd"

const S := preload("res://core/strings.gd")
const DiveView := preload("res://ui/dive_view.gd")

var seed_value := 0
var copied: Label


## snap は底に着いた時の world.snapshot()、news は保存の record_dive の答え {time, combo}。
func setup(snap: Dictionary, news: Dictionary) -> void:
	guard_ms = B.MENU_GUARD_MS
	seed_value = int(snap["seed"])
	backdrop(Kit.C_BG)
	add_label(S.RESULT_TITLE, 64, Kit.C_FOCUS, 800)
	add_label(S.RESULT_MODE % [S.HUD_MODE.get(snap["mode"], ""), seed_value], 24, Kit.C_DIM)
	add_label(S.RESULT_TIME % DiveView.time_text(int(snap["tick"])), 48, Kit.C_TEXT, 700)
	add_label(S.RESULT_STATS % [int(snap["gems_total"]), int(snap["max_combo"]), int(snap["kills"])], 30)
	if news.get("time", false):
		add_label(S.RESULT_NEW_TIME, 30, Kit.C_NEW, 800)
	if news.get("combo", false):
		add_label(S.RESULT_NEW_COMBO, 30, Kit.C_NEW, 800)
	add_gap(20)
	add_button("copy", S.RESULT_COPY)
	add_button("title", S.RESULT_TITLE_BACK)
	copied = add_label("", 20, Kit.C_DIM)
	chosen.connect(_on_chosen)


func _on_chosen(what: String) -> void:
	if what == "copy":
		DisplayServer.clipboard_set(str(seed_value))
		copied.text = S.RESULT_COPIED % seed_value
