# 画面(タイトル・休み部屋・結果・設定・キー・一時停止)の土台: 全面の Control に見た目(Kit.theme)を掛け、ボタンを縦に並べる。
# ボタンを押すと chosen(名前)、「戻る」(Esc・B ボタン)は chosen("back")。フォーカスの移動は Godot の ui_up/ui_down に任せる。
# guard_ms を入れた画面は、出てからその間の決定を受けない(踏むボタンの連打で飛ばない)。写し元: knock-chain の ui/screen.gd(コミット ecb5ef4)。
extends Control

const Kit := preload("res://ui/kit.gd")
const B := preload("res://core/balance.gd")

signal chosen(what: String)

var first_focus: Control
var box := VBoxContainer.new()  # 真ん中の縦の並び
var guard_ms := 0  # 出てからこの ms は決定を受けない
var _shown_at := 0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = Kit.theme()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 14)
	add_child(box)


func _enter_tree() -> void:
	_shown_at = Time.get_ticks_msec()


## 背景を塗る(一時停止は潜りの上に半分透ける色)。
func backdrop(c: Color) -> void:
	var r := ColorRect.new()
	r.color = c
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	move_child(r, 0)


func add_label(text: String, font_size: int, color: Color = Kit.C_TEXT, weight: int = 500) -> Label:
	var l := Kit.label(text, font_size, color, weight)
	box.add_child(l)
	return l


func add_gap(h: float) -> void:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, h)
	box.add_child(gap)


func add_button(id: String, text: String) -> Button:
	var b := Kit.button(id, text)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func() -> void: chosen.emit(id))
	box.add_child(b)
	if first_focus == null:
		first_focus = b
	return b


func focus_first() -> void:
	if first_focus != null and first_focus.is_inside_tree():
		first_focus.grab_focus()


## 出た直後か(guard_ms の間)。
func guarded() -> bool:
	return Time.get_ticks_msec() - _shown_at < guard_ms


func _input(event: InputEvent) -> void:
	if guarded() and event.is_action("ui_accept"):  # ボタンに届く前に捨てる
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel", false):
		accept_event()
		chosen.emit("back")
