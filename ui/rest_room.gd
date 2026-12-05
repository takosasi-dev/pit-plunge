# 休み部屋の画面(FR-11): 区域の終わり。ここまでの宝石・最大連鎖・倒した数・時間を出し、体力が全快したことを伝える。敵は居ない(潜りは止めている)。
# 「先へ潜る」で次の区域へ(次が無ければ底。Phase 3 は区域 1 だけ)。出た直後の決定は受けない(踏むボタンの連打で飛ばない)。戻る(Esc・B)は何もしない。
extends "res://ui/screen.gd"

const S := preload("res://core/strings.gd")
const DiveView := preload("res://ui/dive_view.gd")


## snap は休み部屋に着いた時の world.snapshot()、last は次の区域が無いか。
func setup(snap: Dictionary, last: bool) -> void:
	guard_ms = B.MENU_GUARD_MS
	backdrop(Kit.C_SHADE)
	add_label(S.REST_TITLE, 64, Kit.C_FOCUS, 800)
	add_label(S.REST_CLEARED % int(snap["area"]), 36, Kit.C_TEXT, 700)
	add_label(S.REST_STATS % [int(snap["gems_total"]), int(snap["max_combo"]), int(snap["kills"]), DiveView.time_text(int(snap["tick"]))], 26)
	add_label(S.REST_HEAL, 26, Kit.C_HP)
	if last:
		add_label(S.REST_LAST, 20, Kit.C_DIM)
	add_gap(24)
	add_button("next", S.REST_NEXT)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel", false):
		accept_event()  # 休み部屋から戻る先は無い(一時停止もしない)
