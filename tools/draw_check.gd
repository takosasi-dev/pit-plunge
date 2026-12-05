# 画面の _draw を窓なしで回して、描く関数が止まらないかを確かめる(smoke の記録では起きない場面も通す)。
# 場面: 普段・被弾で光る・倒れた敵が消える途中・連鎖の確定の大きな表示・体力 0・3 区画を抜けた・区画を読めない。
# python tools/gd.py run res://tools/draw_check.gd   全部描けたら DRAW_OK。描く途中のエラーは gd.py が SCRIPT ERROR で拾う。
extends SceneTree

const Main := preload("res://ui/main.tscn")


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	var m: Node = Main.instantiate()
	root.add_child(m)
	await _frames(3)
	var scenes := ["normal", "hurt", "fx", "down", "cleared", "error"]
	var drawn := 0
	for s: String in scenes:
		var now := Time.get_ticks_msec()
		match s:
			"hurt":
				m.world.robot.invuln = 50
				m.fx.on_event({"type": "hurt", "hp": 3}, now)
			"fx":
				var en := {"id": 0, "kind": "blob", "pos": [260.0, 280.0]}
				m.fx.on_event({"type": "stomp", "enemy": en, "combo": 3}, now)
				m.fx.on_event({"type": "dive_kill", "enemy": {"id": 1, "kind": "urchin", "pos": [300.0, 280.0]}}, now)
				m.fx.on_event({"type": "combo_bank", "count": 5, "gems": 0}, now)
				m.world.combo.count = 2
			"down", "cleared", "error":
				m.world._state = s
				m.world.errors = ["区画 test: 試しの理由"]
				m._wait_until = -1
		var before: int = m._draws
		await _frames(2)
		if m._draws <= before:
			print("DRAW_NG %s が描かれなかった" % s)
			quit(1)
			return
		drawn += 1
		print("DRAW %s draws=%d" % [s, m._draws - before])
	print("DRAW_OK %d" % drawn)
	quit(0)
