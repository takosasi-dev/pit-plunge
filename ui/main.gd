# 画面の切り替え(§2): タイトル → 潜り(ui/dive_view.gd) → 休み部屋 → 結果、設定・キーの割り当て・一時停止(FR-11〜FR-19)。
# 保存(save/save_store.gd)を読み、設定とキーをすぐ効かせて書く。窓のフォーカスが外れた・ゲームパッドが抜けたら一時停止(FR-17)。
# --smoke: タイトルで設定を 1 つ変え、いつもの潜りで区域 1 を記録のとおり自動で遊び(一時停止・休み部屋・結果を通る)、保存を読み直して見る。記録 9 本も流す。
extends Node

const B := preload("res://core/balance.gd")
const S := preload("res://core/strings.gd")
const World := preload("res://core/world.gd")
const Replay := preload("res://core/replay.gd")
const ChunkStore := preload("res://core/chunk_store.gd")
const DayIndex := preload("res://core/day_index.gd")
const SaveStore := preload("res://save/save_store.gd")
const DiveView := preload("res://ui/dive_view.gd")
const Sfx := preload("res://audio/sfx.gd")
const Title := preload("res://ui/title.gd")
const RestRoom := preload("res://ui/rest_room.gd")
const Result := preload("res://ui/result.gd")
const Settings := preload("res://ui/settings.gd")
const Keys := preload("res://ui/keys.gd")
const Pause := preload("res://ui/pause.gd")

# キーボードとゲームパッドの初期の割り当て(§9.1)。[キー, ボタン, 軸, 軸の向き]
const BINDINGS := {
	"move_left": [KEY_A, JOY_BUTTON_DPAD_LEFT, JOY_AXIS_LEFT_X, -1.0],
	"move_right": [KEY_D, JOY_BUTTON_DPAD_RIGHT, JOY_AXIS_LEFT_X, 1.0],
	"down": [KEY_S, JOY_BUTTON_DPAD_DOWN, JOY_AXIS_LEFT_Y, 1.0],
	"jump": [KEY_SPACE, JOY_BUTTON_A, -1, 0.0],
	"stomp": [KEY_J, JOY_BUTTON_X, -1, 0.0],
	"restart": [KEY_R, JOY_BUTTON_BACK, -1, 0.0],
	"pause": [KEY_ESCAPE, JOY_BUTTON_START, -1, 0.0],
}
# 画面の操作に足す物(Godot の既定は矢印・Enter・Space・Esc・十字キー・左スティック。J と A・B ボタンが無い)
const UI_EXTRA := {
	"ui_accept": [KEY_J, JOY_BUTTON_A],
	"ui_cancel": [-1, JOY_BUTTON_B],
	"ui_up": [KEY_W, -1],
	"ui_down": [KEY_S, -1],
	"ui_left": [KEY_A, -1],
	"ui_right": [KEY_D, -1],
}
const SMOKE_DIVE := "smoke_area1"  # --smoke のいつもの潜りで流す記録(区域 1 を通す)

var save_path := "user://save.json"  # テストと --smoke は別の場所にする(本物の保存を触らない)
var store: SaveStore
var sfx: Sfx
var dive: DiveView
var menus := CanvasLayer.new()
var screen := ""  # "title" | "dive" | "rest" | "result" | "settings" | "keys" | "pause"
var current: Control  # 今の画面(潜りの間は null か一時停止)
var area_errors: Array = []  # 区画の検査で落ちた理由(タイトルに出す)
var can_dive := true
var dive_day := ""  # 今日の潜りを始めた日(日付が変わる途中でも、始めた日のまま。§10)
var _settings_from := ""  # 設定をどこから開いたか(戻る先)
var _pause_why := ""
# --smoke
var smoke := false
var _smoke_plan: Array = []  # [画面, 送る動作] の列。その画面が出て数フレーム後に動作を送る
var _smoke_wait := 0
var _smoke_seen := {}
var _smoke_screens := {}


static func register_inputs() -> void:
	for action: String in BINDINGS:
		if InputMap.has_action(action):
			continue
		var b: Array = BINDINGS[action]
		InputMap.add_action(action, 0.5)
		var key := InputEventKey.new()
		key.physical_keycode = b[0]
		InputMap.action_add_event(action, key)
		var pad := InputEventJoypadButton.new()
		pad.button_index = b[1]
		InputMap.action_add_event(action, pad)
		if int(b[2]) >= 0:
			var axis := InputEventJoypadMotion.new()
			axis.axis = b[2]
			axis.axis_value = b[3]
			InputMap.action_add_event(action, axis)
	for action: String in UI_EXTRA:
		var e: Array = UI_EXTRA[action]
		if int(e[0]) >= 0:
			var key := InputEventKey.new()
			key.physical_keycode = e[0]
			if not InputMap.action_has_event(action, key):
				InputMap.action_add_event(action, key)
		if int(e[1]) >= 0:
			var pad := InputEventJoypadButton.new()
			pad.button_index = e[1]
			if not InputMap.action_has_event(action, pad):
				InputMap.action_add_event(action, pad)


## キーボードの割り当てを keymap にする(無い動作は初期のキー)。ゲームパッドと軸はそのまま。
static func apply_keys(keymap: Dictionary) -> void:
	for action: String in SaveStore.ACTIONS:
		for e: InputEvent in InputMap.action_get_events(action):
			if e is InputEventKey:
				InputMap.action_erase_event(action, e)
		var k := InputEventKey.new()
		k.physical_keycode = int(keymap.get(action, BINDINGS[action][0]))
		InputMap.action_add_event(action, k)


## 設定から演出の値へ(揺れ 0・半分・普通 → 0・0.5・1、白い光)。
static func effects_of(settings: Dictionary) -> Dictionary:
	return {"shake": float(B.SHAKE_LEVELS.get(str(settings["shake"]), 1.0)), "flash": bool(settings["flash"])}


## 今日の日付(ui が時計を読み、core には種だけを渡す)。[鍵, 種]。
static func today() -> Array:
	var d := Time.get_date_dict_from_system()
	return [DayIndex.key_of(d["year"], d["month"], d["day"]), DayIndex.seed_of(d["year"], d["month"], d["day"])]


func _ready() -> void:
	register_inputs()
	var args := Array(OS.get_cmdline_user_args()) + Array(OS.get_cmdline_args())
	smoke = "--smoke" in args
	if smoke:  # 本物の保存を触らない。前の回の残りで通らないよう、毎回消してから始める
		save_path = "user://smoke/save.json"
		for f: String in ["save.json", "save.broken.json"]:
			DirAccess.remove_absolute("user://smoke".path_join(f))
	store = SaveStore.new(save_path)
	store.load_or_new()
	apply_keys(store.keymap())
	sfx = Sfx.new()
	add_child(sfx)
	dive = DiveView.new()
	dive.sfx = sfx
	dive.visible = false
	dive.rested.connect(_on_rested)
	dive.bottomed.connect(_on_bottom)
	dive.event_seen.connect(_smoke_count)
	add_child(dive)
	add_child(menus)
	_apply_settings()
	var probe := World.new(1)  # 区域を組めるか(組めなければタイトルに理由。§10)
	area_errors = probe.errors
	can_dive = probe.state() != "error"
	Input.joy_connection_changed.connect(_on_joy_connection)
	if smoke:
		_smoke_setup()
	show_title()


func _apply_settings() -> void:
	var fx := effects_of(store.data["settings"])
	dive.set_effects(fx["shake"], fx["flash"])
	sfx.set_volume(float(store.setting("sfx")))


func _set_screen(screen_name: String, node: Control) -> void:
	if current != null:  # すぐ木から外す(同じフレームの入力を古い画面が受けないように)
		menus.remove_child(current)
		current.queue_free()
	current = node
	screen = screen_name
	if node != null:
		menus.add_child(node)
		node.focus_first()
	_smoke_wait = 0


func show_title() -> void:
	dive.visible = false
	dive.paused = true
	var t := Title.new()
	var day: Array = today()
	t.setup(store.normal(), day[0], store.daily(day[0]), store.broken, area_errors, can_dive)
	t.chosen.connect(_on_title)
	_set_screen("title", t)


func _on_title(what: String) -> void:
	match what:
		"normal", "daily":
			start_dive(what)
		"settings":
			show_settings("title")
		"quit":
			get_tree().quit(0)


## 潜りを始める(FR-13)。いつもの潜りは毎回違う種、今日の潜りは日付の種。--smoke は記録の区画と入力で遊ぶ。
func start_dive(mode: String) -> void:
	var w: World
	var inputs: Array = []
	if smoke:
		var rec := Replay.load_replay(SMOKE_DIVE)
		w = Replay.world_of(rec)
		inputs = Replay.expand(rec.get("inputs", []))
	elif mode == "daily":
		var day: Array = today()
		dive_day = day[0]
		w = World.new(day[1], "daily")
	else:
		w = World.new(int(Time.get_unix_time_from_system()) & 0x7FFFFFFF, "normal")
	_set_screen("dive", null)
	dive.visible = true
	dive.start(w, inputs)


func show_settings(from: String) -> void:
	_settings_from = from
	var s := Settings.new()
	s.setup(store.data["settings"], from == "pause")
	s.setting_changed.connect(_on_setting_changed)
	s.chosen.connect(_on_settings)
	_set_screen("settings", s)


## 設定はすぐ効いて保存される(FR-18)。
func _on_setting_changed(key: String, value: Variant) -> void:
	store.set_setting(key, value)
	_apply_settings()


func _on_settings(what: String) -> void:
	if what == "keys":
		show_keys()
	elif _settings_from == "pause":
		pause(_pause_why)
	else:
		show_title()


func show_keys() -> void:
	var k := Keys.new()
	k.setup(_settings_from == "pause")
	k.key_changed.connect(_on_key_changed.bind(k))
	k.chosen.connect(_on_keys.bind(k))
	_set_screen("keys", k)


func _on_key_changed(action: String, keycode: int, k: Keys) -> void:
	store.set_key(action, keycode)
	apply_keys(store.keymap())
	k.refresh()


func _on_keys(what: String, k: Keys) -> void:
	if what == "reset":
		store.reset_keys()
		apply_keys(store.keymap())
		k.refresh()
	else:
		show_settings(_settings_from)


## 一時停止(FR-17)。潜っている時(と、一時停止から開いた設定)だけ効く。why: "key"(自分で)・"focus"(窓)・"pad"(ゲームパッドが抜けた)。
func pause(why: String) -> void:
	var from_pause := screen in ["settings", "keys"] and _settings_from == "pause"
	if screen != "dive" and not from_pause:
		return
	_pause_why = why
	dive.paused = true
	var p := Pause.new()
	p.setup(why)
	p.chosen.connect(_on_pause)
	_set_screen("pause", p)


func _on_pause(what: String) -> void:
	match what:
		"resume":
			_set_screen("dive", null)
			dive.resume()
		"restart":
			_set_screen("dive", null)
			dive.restart_area()
			dive.resume()
		"settings":
			show_settings("pause")
		"quit":  # この潜りは記録しない
			show_title()


func _unhandled_input(event: InputEvent) -> void:
	if screen == "dive" and event.is_action_pressed("pause", false):
		get_viewport().set_input_as_handled()
		pause("key")


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and screen == "dive" and not smoke:
		pause("focus")


func _on_joy_connection(_device: int, connected: bool) -> void:
	if not connected and screen == "dive":
		pause("pad")


## 区域を抜けた: 休み部屋の画面(潜りは止まっている)。
func _on_rested() -> void:
	var snap := dive.world.snapshot()
	var r := RestRoom.new()
	r.setup(snap, dive.world.ordered or ChunkStore.area_def(dive.world.area + 1).is_empty())
	r.chosen.connect(_on_rest)
	_set_screen("rest", r)


func _on_rest(what: String) -> void:
	if what == "next":
		_set_screen("dive", null)
		dive.next_area()


## 底に着いた: 記録して結果の画面へ(FR-12・FR-14・FR-15)。
func _on_bottom() -> void:
	var w := dive.world
	var snap := w.snapshot()
	var news := store.record_dive(w.mode, dive_day, int(snap["tick"]), int(snap["gems_total"]), int(snap["max_combo"]), int(snap["area"]))
	var r := Result.new()
	r.setup(snap, news)
	r.chosen.connect(_on_result)
	dive.visible = false
	_set_screen("result", r)


func _on_result(what: String) -> void:
	if what == "title" or what == "back":
		show_title()


# --- --smoke ---------------------------------------------------------------

func _smoke_setup() -> void:
	get_tree().create_timer(B.SMOKE_TIMEOUT_SECONDS).timeout.connect(_smoke_end.bind(false))
	# タイトル → 設定で揺れを 1 つ変えて戻る → いつもの潜り → 途中で止めてつづける → 休み部屋 → 結果(種をコピー → タイトルへ)
	_smoke_plan = [["title", "ui_down"], ["title", "ui_down"], ["title", "ui_accept"], ["settings", "ui_down"], ["settings", "ui_accept"],
		["settings", "ui_cancel"], ["title", "ui_accept"], ["dive", "pause"], ["pause", "ui_accept"], ["rest", "ui_accept"],
		["result", "ui_accept"], ["result", "ui_down"], ["result", "ui_accept"], ["title", "end"]]


func _process(_delta: float) -> void:
	if not smoke or _smoke_plan.is_empty():
		return
	_smoke_screens[screen] = true
	var step: Array = _smoke_plan[0]
	if screen != step[0] or (current != null and current.guarded()):
		return
	_smoke_wait += 1
	if _smoke_wait < B.SMOKE_MENU_FRAMES:
		return
	_smoke_plan.pop_front()
	_smoke_wait = 0
	if step[1] == "end":
		_smoke_end(true)
		return
	for pressed: bool in [true, false]:
		var ev := InputEventAction.new()
		ev.action = step[1]
		ev.pressed = pressed
		Input.parse_input_event(ev)


func _smoke_count(e: Dictionary) -> void:
	if smoke:
		Replay.count(_smoke_seen, e)


func _smoke_end(finished: bool) -> void:
	var saved := SaveStore.new(save_path)  # 書いた保存を読み直して見る
	saved.load_or_new()
	var n := saved.normal()
	var keys := _smoke_seen.keys()
	keys.sort()
	print("SMOKE dive %s" % " ".join(keys.map(func(k: String) -> String: return "%s=%d" % [k, _smoke_seen[k]])))
	var frames: int = dive.actor.frames_seen if dive.actor != null else 0
	print("SMOKE screens=%s best_ticks=%d best_combo=%d shake=%s sfx=%d draws=%d robot_frames=%d" % [",".join(_smoke_screens.keys()),
		int(n["best_ticks"]), int(n["best_combo"]), saved.setting("shake"), sfx.played, dive.draws, frames])
	var ok: bool = finished and not saved.broken and int(n["best_ticks"]) > 0 and int(n["best_combo"]) >= 3 and saved.setting("shake") == "0"
	ok = ok and dive.draws > 0 and frames > 0
	for k: String in ["stomp", "dive_kill", "combo_bank", "area_clear", "bottom", "gem"]:
		ok = ok and int(_smoke_seen.get(k, 0)) > 0
	for s: String in ["title", "settings", "dive", "pause", "rest", "result"]:
		ok = ok and _smoke_screens.has(s)
	# Phase 1〜2 の記録(区画ごとの物)も、書き出した物で expect のとおりか(画面なしで流す)
	for run_name: String in Replay.SMOKE:
		var rec := Replay.load_replay(run_name)
		var r := Replay.run(rec)
		var miss := Replay.unmet(rec, r["counts"], r["state"])
		print("SMOKE run=%s end=%s%s" % [run_name, r["state"], "" if miss.is_empty() else "  NG " + "; ".join(miss)])
		ok = ok and miss.is_empty()
	if ok:
		print("SMOKE_OK")
	get_tree().quit(0 if ok else 1)
