# 画面のテスト(窓なし): パッドの A でフォーカス中のボタンが押される・B で戻る・窓のフォーカスが外れた/パッドが抜けたら一時停止(FR-17)・
# 止めている間は潜りの時計も止まる・つづけた時に押したままの跳ぶで跳ばない・休み部屋と結果は出た直後の決定を受けない・設定はすぐ効いて保存(FR-18)・
# キーの割り当て(FR-19)・底で記録して結果(FR-14・FR-15)・今日の潜りは日付の種(FR-13)。main.gd を木に入れて動かす。保存は user://test_main/。
extends "res://tests/suite.gd"

const B := preload("res://core/balance.gd")
const Main := preload("res://ui/main.gd")
const SaveStore := preload("res://save/save_store.gd")
const S := preload("res://core/strings.gd")
const DIR := "user://test_main"


static func make_main() -> Main:
	DirAccess.make_dir_recursive_absolute(DIR)
	for f: String in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR.path_join(f))
	var m := Main.new()
	m.save_path = DIR.path_join("save.json")
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	return m


static func press(m: Main, ev: InputEvent) -> void:
	for pressed: bool in [true, false]:
		var e: InputEvent = ev.duplicate()
		e.set("pressed", pressed)
		m.get_viewport().push_input(e)


static func pad(button: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	return e


static func action(name: String) -> InputEventAction:
	var e := InputEventAction.new()
	e.action = name
	e.pressed = true
	return e


## 底に着くまで(区域を抜けたことにして)進める。
static func reach_bottom(m: Main) -> void:
	var w: Object = m.dive.world
	w.robot.pos = Vector2(260, w.tiles.height + B.ROBOT_H + 1.0)
	w.robot.on_ground = false
	m.dive._process(0.02)
	m.dive._process(float(B.REST_WAIT_MS) / 1000.0 + 0.1)
	m.current._shown_at -= B.MENU_GUARD_MS  # 出た直後の守りを過ぎたことにする
	m._on_rest("next")


func test_pad_a_presses_focused_button_and_b_goes_back() -> bool:
	var m := make_main()
	eq(m.screen, "title", "タイトルから始まる")
	eq(m.current.first_focus.name, &"normal", "最初はいつもの潜りを選んでいる")
	press(m, pad(JOY_BUTTON_A))
	eq(m.screen, "dive", "A ボタンで「いつもの潜り」が押される")
	eq(m.dive.world.mode, "normal", "いつもの潜り")
	m.free()
	m = make_main()
	m.show_settings("title")
	press(m, pad(JOY_BUTTON_B))
	eq(m.screen, "title", "B ボタンで戻る")
	m.free()
	return true


func test_auto_pause_on_focus_out_and_pad_unplug() -> bool:
	var m := make_main()
	m.start_dive("normal")
	m.dive._process(0.1)
	var t0: int = m.dive.world.tick
	ok(t0 > 0, "潜りが進む")
	m.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	eq(m.screen, "pause", "窓のフォーカスが外れたら止まる")
	ok(m.dive.paused, "潜りが止まる")
	eq(m.dive.actor.speed_scale, 0.0, "ロボの絵も止まる")
	var c0: int = m.dive.clock
	m.dive._process(0.5)
	eq(m.dive.world.tick, t0, "止めている間は進まない")
	eq(m.dive.clock, c0, "潜りの時計も止まる(演出・待ち・長押し・敵のコマ)")
	m._on_pause("resume")
	eq(m.screen, "dive", "つづける")
	m.dive._process(0.1)
	ok(m.dive.world.tick > t0, "また進む")
	m._on_joy_connection(0, false)
	eq(m.screen, "pause", "ゲームパッドが抜けたら止まる")
	m._on_pause("resume")
	m._on_joy_connection(0, true)
	eq(m.screen, "dive", "つながった時は止めない")
	# Esc(pause)で止めて、同じ Esc で開いてすぐ閉じない。もう一度でつづける
	m.get_viewport().push_input(action("pause"))
	eq(m.screen, "pause", "Esc で止まる")
	m.get_viewport().push_input(action("pause"))
	eq(m.screen, "dive", "もう一度 Esc でつづける")
	m.show_title()
	m.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	eq(m.screen, "title", "潜りの外では止めない")
	m.free()
	return true


func test_resume_with_jump_held_does_not_jump() -> bool:
	var m := make_main()
	m.start_dive("normal")
	for i in 60:  # 区画 1 の床に立つまで
		m.dive._process(0.05)
	ok(m.dive.world.robot.on_ground, "床に立った")
	m.pause("key")
	Input.action_press("jump")  # 「つづける」を Space で押して、まだ離していない
	m._on_pause("resume")
	m.dive._process(0.05)
	ok(m.dive.world.robot.on_ground, "押したままの跳ぶでは跳ばない")
	Input.action_release("jump")
	m.dive._process(0.05)
	Input.action_press("jump")
	m.dive._process(0.05)
	Input.action_release("jump")
	ok(not m.dive.world.robot.on_ground, "離してから押せば跳ぶ")
	m.free()
	return true


func test_rest_and_result_ignore_accept_right_after_shown() -> bool:
	var m := make_main()
	m.start_dive("normal")
	var w: Object = m.dive.world
	w.robot.pos = Vector2(260, w.tiles.height + B.ROBOT_H + 1.0)
	w.robot.on_ground = false
	m.dive._process(0.02)
	eq(w.state(), "rest", "区域を抜けた")
	eq(m.screen, "dive", "抜けた所を少し見せる")
	m.dive._process(float(B.REST_WAIT_MS) / 1000.0 + 0.1)
	eq(m.screen, "rest", "休み部屋の画面")
	press(m, pad(JOY_BUTTON_A))
	eq(m.screen, "rest", "出た直後の決定は受けない(連打で飛ばない)")
	press(m, pad(JOY_BUTTON_B))
	eq(m.screen, "rest", "戻るでは何もしない")
	m.current._shown_at -= B.MENU_GUARD_MS
	press(m, pad(JOY_BUTTON_A))
	eq(m.screen, "result", "少し後の決定で先へ(区域 2 が無いので底 → 結果)")
	press(m, pad(JOY_BUTTON_A))
	eq(m.screen, "result", "結果も出た直後の決定は受けない")
	m.current._shown_at -= B.MENU_GUARD_MS
	press(m, pad(JOY_BUTTON_A))
	ok(m.current.copied.text != "", "種をコピーした(中身は窓なしでは見ない)")
	press(m, pad(JOY_BUTTON_B))
	eq(m.screen, "title", "結果から戻るとタイトル")
	m.free()
	return true


func test_bottom_records_and_title_shows_them() -> bool:
	var m := make_main()
	m.start_dive("normal")
	m.dive.world.max_combo = 5
	m.dive.world.tick = 600
	reach_bottom(m)
	eq(m.screen, "result", "結果")
	var n: Dictionary = m.store.normal()
	eq([int(n["best_ticks"]), int(n["best_combo"]), int(n["areas"])], [m.dive.world.tick, 5, 1], "いつもの潜りの記録(区域 1 の潜り)")
	var again := SaveStore.new(m.save_path)
	again.load_or_new()
	eq(int(again.normal()["best_combo"]), 5, "保存に書いた")
	m._on_result("title")
	var texts: Array = m.current.box.get_children().filter(func(c: Node) -> bool: return c is Label).map(func(l: Label) -> String: return l.text)
	ok(texts.any(func(t: String) -> bool: return "5" in t and "最速" in t), "タイトルにいつもの潜りの記録: %s" % [texts])
	m.free()
	return true


func test_daily_uses_date_seed_and_records_day() -> bool:
	var m := make_main()
	m._on_title("daily")
	var day: Array = Main.today()
	eq(m.dive.world.mode, "daily", "今日の潜り")
	eq(m.dive.world.seed_value, int(day[1]), "日付の種")
	eq(m.dive_day, day[0], "始めた日")
	reach_bottom(m)
	ok(not m.store.daily(day[0]).is_empty(), "その日の記録")
	eq(int(m.store.normal()["best_ticks"]), 0, "いつもの潜りの記録には入らない")
	m.free()
	return true


func test_settings_apply_now_and_save() -> bool:
	var m := make_main()
	m.show_settings("title")
	var s: Control = m.current
	s.step("shake", 1)  # 普通 → なし
	s.step("flash", 1)
	s.step("sfx", -1)
	eq(m.dive.fx.shake_scale, 0.0, "揺れ 0 がすぐ効く")
	eq(m.dive.fx.flash_on, false, "光なしがすぐ効く")
	ok(absf(m.sfx.volume - (B.DEFAULT_SFX - B.SFX_STEP)) < 0.001, "音量がすぐ効く")
	var again := SaveStore.new(m.save_path)
	again.load_or_new()
	eq(again.setting("shake"), "0", "揺れが保存される")
	eq(again.setting("flash"), false, "光が保存される")
	s.step("shake", 1)
	eq(m.dive.fx.shake_scale, 0.5, "半分")
	m.free()
	eq(Main.effects_of({"shake": "half", "flash": true}), {"shake": 0.5, "flash": true}, "半分")
	eq(Main.effects_of({"shake": "full", "flash": false}), {"shake": 1.0, "flash": false}, "普通・光なし")
	return true


func test_key_remap_applies_and_saves() -> bool:
	var m := make_main()
	m.show_settings("title")
	m._on_settings("keys")
	eq(m.screen, "keys", "キーの割り当ての画面")
	var k: Control = m.current
	k._wait("jump")
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_K
	ev.pressed = true
	m.get_viewport().push_input(ev)
	var has_k := func(a: String, code: Key) -> bool:
		return InputMap.action_get_events(a).any(func(e: InputEvent) -> bool: return e is InputEventKey and e.physical_keycode == code)
	ok(has_k.call("jump", KEY_K), "跳ぶが K になった")
	ok(not has_k.call("jump", KEY_SPACE), "前の Space は外れた")
	ok(InputMap.action_get_events("jump").any(func(e: InputEvent) -> bool: return e is InputEventJoypadButton), "パッドの A はそのまま")
	var again := SaveStore.new(m.save_path)
	again.load_or_new()
	eq(int(again.keymap().get("jump", 0)), KEY_K, "保存される")
	k._wait("stomp")
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	m.get_viewport().push_input(esc)
	ok(has_k.call("stomp", KEY_J), "Esc でやめると変わらない")
	eq(m.screen, "keys", "やめても画面は残る")
	m._on_keys("reset", k)
	ok(has_k.call("jump", KEY_SPACE), "初めに戻す")
	m._on_keys("back", k)
	eq(m.screen, "settings", "戻ると設定")
	m.free()
	return true


func test_title_without_area_shows_reason() -> bool:
	var m := make_main()
	m.can_dive = false
	m.area_errors = ["区域 1: 候補の区画が 0 枚で、空きの 9 枚に足りない"]
	m.show_title()
	ok(m.current.find_child("normal", true, false) == null, "潜りのボタンを出さない(§10)")
	eq(m.current.first_focus.name, &"settings", "設定は選べる")
	m.free()
	return true


func test_broken_save_at_startup_moves_aside_and_starts_new() -> bool:
	# 壊れた save.json で起動すると、save.broken.json に退避して新しく始まり、タイトルに 1 行出て、潜れる(共通 §3)
	DirAccess.make_dir_recursive_absolute(DIR)
	for f: String in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR.path_join(f))
	var bad := FileAccess.open(DIR.path_join("save.json"), FileAccess.WRITE)
	bad.store_string("{ 壊れた")
	bad.close()
	var m := Main.new()
	m.save_path = DIR.path_join("save.json")
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	ok(FileAccess.file_exists(DIR.path_join("save.broken.json")), "save.broken.json ができた")
	eq(FileAccess.get_file_as_string(DIR.path_join("save.broken.json")), "{ 壊れた", "壊れた中身はそのまま")
	var texts: Array = m.current.box.get_children().filter(func(c: Node) -> bool: return c is Label).map(func(l: Label) -> String: return l.text)
	ok(texts.has(S.SAVE_BROKEN), "タイトルに 1 行出る")
	press(m, pad(JOY_BUTTON_A))
	eq(m.screen, "dive", "いつもの潜りを選べる")
	var again := SaveStore.new(m.save_path)
	again.load_or_new()
	ok(not again.broken, "新しい save.json は読める")
	m.free()
	return true
