# 区域 1 に入力の列を流して、起きた事を印字する(区画と記録を作る時の道具。窓なし)。
# python tools/gd.py run res://tools/try_replay.gd "40:R,30:RJ,300:" [4] [a1_bats,a1_jelly]   (回数:文字 を , で区切る。文字は core/replay.gd の決まり)
# 2 つ目の引数でその tick おきにロボの位置(0 で出さない)。3 つ目で積む区画(省くと種 42 の区域 1)。最後は「RESULT 状態 倒した数/敵の数 最大連鎖 体力 tick」。写し元: knock-chain の tools/try_replay.gd(コミット acc40f8)。
extends SceneTree

const World := preload("res://core/world.gd")
const Replay := preload("res://core/replay.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var every := args[1].to_int() if args.size() > 1 else 0
	var rec := {"seed": 42, "chunks": Array(args[2].split(",")) if args.size() > 2 else []}
	var w := Replay.world_of(rec)
	if not w.errors.is_empty():
		print(w.errors)
	for inp: Dictionary in Replay.expand(Replay.parse(args[0])):
		w.step(inp)
		if every > 0 and w.tick % every == 0:
			var r: Dictionary = w.snapshot()["robot"]
			print("%5d pos=(%.0f,%.0f) vel=(%.0f,%.0f) %s dives=%d" % [w.tick, r["pos"][0], r["pos"][1], r["vel"][0], r["vel"][1], r["anim"], r["dives"]])
		for e: Dictionary in w.events():
			if e["type"] != "land" or every > 0:
				print("%5d %s  robot=(%.0f,%.0f)" % [w.tick, e, w.robot.pos.x, w.robot.pos.y])
		if w.state() != "playing":
			break
	var dead := w.enemies.filter(func(e: Variant) -> bool: return not e.alive).size()
	print("RESULT %s %d/%d %d %d %d" % [w.state(), dead, w.enemies.size(), w.max_combo, w.robot.hp, w.tick])
	quit(0)
