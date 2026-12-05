# キーの割り当ての画面(FR-19、推奨): 動作(§9.1)ごとに今のキーを出し、選んで決定 → 次に押したキーにする。Esc(パッドの B)でやめる。
# 変えたら key_changed(動作, キー) を出す(main が保存して InputMap に入れ直す)。「初めに戻す」は chosen("reset")。ゲームパッドの割り当ては変えない。
# 写し元: parry-storm の ui/keys_view.gd(コミット 1c0a1b5)。このゲームの画面の土台(screen.gd)に合わせた。
extends "res://ui/screen.gd"

const S := preload("res://core/strings.gd")
const SaveStore := preload("res://save/save_store.gd")

signal key_changed(action: String, keycode: int)

var waiting := ""  # キーを待っている動作
var rows := {}  # 動作 → ボタン


func setup(shaded: bool) -> void:
	backdrop(Kit.C_SHADE if shaded else Kit.C_BG)
	box.add_theme_constant_override("separation", 8)
	add_label(S.KEYS_TITLE, 40, Kit.C_FOCUS, 800)
	add_label(S.KEYS_GUIDE, 18, Kit.C_DIM)
	for a: String in SaveStore.ACTIONS:
		var b := Kit.button("key_" + a, "", 24, 560.0)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(_wait.bind(a))
		box.add_child(b)
		rows[a] = b
		if first_focus == null:
			first_focus = b
	add_button("reset", S.KEYS_RESET).custom_minimum_size.x = 560
	add_button("back", S.BACK).custom_minimum_size.x = 240
	refresh()


## キーボードの今のキーの名前(無ければ -)。
static func key_name(action: String) -> String:
	for e: InputEvent in InputMap.action_get_events(action):
		if e is InputEventKey:
			return OS.get_keycode_string((e as InputEventKey).physical_keycode)
	return "-"


func refresh() -> void:
	for a: String in rows:
		rows[a].text = S.KEYS_ROW % [S.ACTION_NAMES[a], S.KEYS_WAIT if a == waiting else key_name(a)]


func _wait(action: String) -> void:
	waiting = action
	refresh()


## 待っている間の次のキーで割り当てる。Esc(とパッドの B)はやめる。
func _input(event: InputEvent) -> void:
	if waiting == "":
		super._input(event)
		return
	if event is InputEventJoypadButton and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_stop_waiting()
		return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	get_viewport().set_input_as_handled()
	var key := (event as InputEventKey).physical_keycode
	var action := waiting
	if key != KEY_ESCAPE and key != KEY_NONE:
		key_changed.emit(action, key)
	_stop_waiting()


func _stop_waiting() -> void:
	var was := waiting
	waiting = ""
	refresh()
	rows[was].grab_focus()
