# 一時停止の画面(FR-17): 潜りの上に半分透けて重ねる。「つづける・区域の頭から・設定・タイトルへ(記録しない)」。
# 自分で止めた(Esc・Start)か、窓のフォーカスが外れた・ゲームパッドが抜けたので止めたかを 1 行出す。
# Esc・Start・戻る(B ボタン)は「つづける」と同じ。写し元: knock-chain の ui/pause.gd(コミット ecb5ef4)。
extends "res://ui/screen.gd"

const S := preload("res://core/strings.gd")


func setup(why: String) -> void:
	backdrop(Kit.C_SHADE)
	add_label(S.PAUSE, 56, Kit.C_FOCUS, 800)
	if S.PAUSE_WHY.get(why, "") != "":
		add_label(S.PAUSE_WHY[why], 24, Kit.C_TEXT)
	add_button("resume", S.PAUSE_RESUME)
	add_button("restart", S.PAUSE_RESTART)
	add_button("settings", S.PAUSE_SETTINGS)
	add_button("quit", S.PAUSE_QUIT)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel", false) or event.is_action_pressed("pause", false):
		accept_event()
		chosen.emit("resume")
