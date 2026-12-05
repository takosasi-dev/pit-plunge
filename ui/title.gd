# タイトルの画面(FR-13・FR-15): 題名と「いつもの潜り・今日の潜り・設定・おわる」、記録(いつもの最速と最大連鎖・今日の記録)。
# 区画を読めず潜れない時は潜りのボタンを出さずに理由を出す(§10)。保存が壊れていて新しく始めた時は 1 行出す。
extends "res://ui/screen.gd"

const S := preload("res://core/strings.gd")
const DiveView := preload("res://ui/dive_view.gd")


## normal は保存の normal、today は今日の日付の鍵、daily はその日の記録(空なら未)、errors は区画の検査で落ちた理由、
## can_dive は区域を組めるか(候補が足りなければ偽。§10)。
func setup(normal: Dictionary, today: String, daily: Dictionary, save_broken: bool, errors: Array, can_dive: bool) -> void:
	backdrop(Kit.C_BG)
	add_label(S.TITLE, 96, Kit.C_FOCUS, 800)
	add_label(S.SUBTITLE, 30, Kit.C_TEXT, 500)
	add_gap(30)
	if can_dive:
		add_button("normal", S.TITLE_NORMAL)
		add_button("daily", S.TITLE_DAILY)
	if not errors.is_empty():
		if not can_dive:
			add_label(S.AREA_ERROR, 28, Kit.C_HP, 700)
		var l := add_label("\n".join(errors), 16, Kit.C_HP if not can_dive else Kit.C_DIM)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 1000
	add_button("settings", S.TITLE_SETTINGS)
	add_button("quit", S.TITLE_QUIT)
	add_gap(24)
	var best := int(normal["best_ticks"])
	add_label(S.REC_NORMAL % [DiveView.time_text(best), int(normal["best_combo"])] if best > 0 else S.REC_NORMAL_NONE, 22, Kit.C_TEXT)
	if daily.is_empty():
		add_label(S.REC_DAILY_NONE % today, 22, Kit.C_DIM)
	else:
		add_label(S.REC_DAILY % [today, DiveView.time_text(int(daily["ticks"])), int(daily["gems"]), int(daily["combo"])], 22, Kit.C_TEXT)
	if save_broken:
		add_label(S.SAVE_BROKEN, 20, Kit.C_HP)
	add_label(S.MENU_HINT, 18, Kit.C_DIM)
