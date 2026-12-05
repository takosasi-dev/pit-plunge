# §8.2 の材料: world.step() 1 回の時間(中央値・99%・最大)を窓なしで測って印字する。
# 1. 記録(data/replays/area1.json)で区域 1 の 3 区画を通す(何回か繰り返す)。2. 床に敵 24 体の箱ででたらめに動く(重い方の目安)。
# python tools/gd.py run res://tools/bench_step.gd [繰り返す回数]
extends SceneTree

const B := preload("res://core/balance.gd")
const World := preload("res://core/world.gd")
const Replay := preload("res://core/replay.gd")
const Rng := preload("res://core/rng.gd")
const T := preload("res://tests/test_robot.gd")


func _report(label: String, times: Array) -> void:
	times.sort()
	var total := 0
	for x: int in times:
		total += x
	var n := times.size()
	print("BENCH %s steps=%d median=%dus p99=%dus max=%dus mean=%dus (1 tick = %dus)" % [label, n, times[n / 2], times[int(n * 0.99)],
		times[-1], total / n, 1000000 / B.TICK_HZ])


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var loops := args[0].to_int() if args.size() > 0 else 10
	var rec := Replay.load_replay("area1")
	var inputs := Replay.expand(rec["inputs"])
	var times: Array = []
	for k in loops:
		var w := World.new(int(rec["seed"]))
		for inp: Dictionary in inputs:
			var t0 := Time.get_ticks_usec()
			w.step(inp)
			times.append(Time.get_ticks_usec() - t0)
			w.events()
			if w.state() != "playing":
				break
	_report("area1_replay", times)
	var enemies: Array = []
	for c in range(1, 13):
		enemies.append(["blob" if c % 2 == 0 else "urchin", c, 16])
		enemies.append(["urchin", c, 8])
	var w2 := T.world_with(enemies)
	var rng := Rng.new(5)
	var keys := ["", "L", "R", "RJ", "LJ", "S", "DS"]
	var times2: Array = []
	for i in 6000:
		var inp := T.inp(keys[rng.range_int(keys.size())])
		w2.robot.hp = B.PLAYER_HP
		for e in w2.enemies:
			e.alive = true
		w2.hitstop_left = 0
		var t0 := Time.get_ticks_usec()
		w2.step(inp)
		times2.append(Time.get_ticks_usec() - t0)
		w2.events()
	_report("arena_24_enemies", times2)
	quit(0)
