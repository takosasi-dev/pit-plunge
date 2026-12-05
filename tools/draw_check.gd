# 画面の _draw を窓なしで回して、描く関数が止まらないかを確かめる(smoke の記録では起きない場面も通す)。
# 場面: 潜りの 普段・被弾で光る・倒れた敵が消える途中・連鎖の確定の大きな表示・体力 0・休み部屋・区画を読めない、と画面 6 つ。
# python tools/gd.py run res://tools/draw_check.gd   全部描けたら DRAW_OK。描く途中のエラーは gd.py が SCRIPT ERROR で拾う。保存は user://draw_check/。
extends SceneTree

const Main := preload("res://ui/main.gd")


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	var m := Main.new()
	m.save_path = "user://draw_check/save.json"
	root.add_child(m)
	m.start_dive("normal")
	await _frames(3)
	var d: Node2D = m.dive
	var drawn := 0
	for s: String in ["normal", "hurt", "fx", "down", "rest", "error"]:
		var now: int = d.clock
		match s:
			"hurt":
				d.world.robot.invuln = 50
				d.fx.on_event({"type": "hurt", "hp": 3}, now)
			"fx":
				var en := {"id": 0, "kind": "blob", "pos": [260.0, 280.0]}
				d.fx.on_event({"type": "stomp", "enemy": en, "combo": 3}, now)
				d.fx.on_event({"type": "dive_kill", "enemy": {"id": 1, "kind": "urchin", "pos": [300.0, 280.0]}}, now)
				d.fx.on_event({"type": "combo_bank", "count": 5, "gems": 0}, now)
				d.world.combo.count = 2
			"down", "rest", "error":
				d.world._state = s
				d.world.errors = ["区画 test: 試しの理由"]
				d._wait_until = -1
		var before: int = d.draws
		await _frames(2)
		if d.draws <= before:
			print("DRAW_NG %s が描かれなかった" % s)
			quit(1)
			return
		drawn += 1
		print("DRAW %s draws=%d" % [s, d.draws - before])
	# 画面: 作って 2 フレーム回す(Control の描き方は Godot の物。ここでは止まらないことだけ見る)
	d.world._state = "rest"
	var snap: Dictionary = d.world.snapshot()
	for s: String in ["title", "settings", "keys", "pause", "rest", "result"]:
		match s:
			"title":
				m.show_title()
			"settings":
				m.show_settings("title")
			"keys":
				m.show_keys()
			"pause":
				m.screen = "dive"
				m.pause("focus")
			"rest":
				m._on_rested()
			"result":
				var r := Main.Result.new()
				r.setup(snap, {"time": true, "combo": true})
				m._set_screen("result", r)
		await _frames(2)
		if m.screen != s or m.current == null:
			print("DRAW_NG 画面 %s が出なかった(%s)" % [s, m.screen])
			quit(1)
			return
		drawn += 1
		print("DRAW screen %s" % s)
	print("DRAW_OK %d" % drawn)
	quit(0)
