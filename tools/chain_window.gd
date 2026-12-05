# §8.2 の材料(R-1 の目安): 区画 2 で 3 連鎖が出る入力の幅を調べる(窓なし。人の手の代わりではない)。
# 記録(data/replays/area1.json)の 3 か所の長さを振る: 区画 1 の出口で右へ歩く長さ(区画 2 へ落ちる x が変わる)・A を踏んだ後の右・B を踏んだ後の右。
# 区画 2 の中で連鎖が 3 以上になった組の割合と、それぞれで通る長さの幅を印字する。 python tools/gd.py run res://tools/chain_window.gd
extends SceneTree

const B := preload("res://core/balance.gd")
const World := preload("res://core/world.gd")
const Replay := preload("res://core/replay.gd")
const SEG_ENTRY := 10  # inputs の何番目か: 区画 1 の出口の足場から右へ歩く
const SEG_AB := 12  # A を踏んだ後の右
const SEG_BC := 14  # B を踏んだ後の右


## [区画 2 の中の最大の連鎖, 区画 2 へ入った時の x]。
func _try(rec: Dictionary, entry: int, ab: int, bc: int) -> Array:
	var segs: Array = rec["inputs"].duplicate(true)
	segs[SEG_ENTRY][0] = entry
	segs[SEG_AB][0] = ab
	segs[SEG_BC][0] = bc
	var w := World.new(int(rec["seed"]))
	var best := 0
	var x_in := -1.0
	var chunk_h := B.CHUNK_ROWS * B.TILE_PX
	for inp: Dictionary in Replay.expand(segs):
		w.step(inp)
		w.events()
		if w.robot.pos.y >= chunk_h and w.robot.pos.y < 2 * chunk_h:
			if x_in < 0.0:
				x_in = w.robot.pos.x
			best = maxi(best, w.combo.count)
		if w.robot.pos.y >= 2 * chunk_h or w.state() != "playing":
			break
	return [best, x_in]


func _initialize() -> void:
	var rec := Replay.load_replay("area1")
	var hits := 0
	var total := 0
	var ok := {SEG_ENTRY: {}, SEG_AB: {}, SEG_BC: {}}
	var xs := {}
	for entry in range(4, 41, 4):
		for ab in range(10, 61, 5):
			for bc in range(10, 61, 5):
				var r := _try(rec, entry, ab, bc)
				xs[entry] = r[1]
				total += 1
				if r[0] >= 3:
					hits += 1
					ok[SEG_ENTRY][entry] = true
					ok[SEG_AB][ab] = true
					ok[SEG_BC][bc] = true
	var span := func(d: Dictionary) -> String:
		if d.is_empty():
			return "なし"
		var k := d.keys()
		k.sort()
		return "%d〜%d tick" % [k[0], k[-1]]
	var entries := xs.keys()
	entries.sort()
	print("CHAIN_WINDOW 出口で歩く長さ→区画 2 の頭を越えた時の x: %s" % ", ".join(entries.map(func(e: int) -> String: return "%d tick→x %.0f" % [e, xs[e]])))
	print("CHAIN_WINDOW 3 連鎖以上 %d / %d 組(%.0f%%)。出口で歩く %s、A→B の右 %s、B→C の右 %s(1 tick = 1/120 秒)" % [hits, total,
		100.0 * hits / total, span.call(ok[SEG_ENTRY]), span.call(ok[SEG_AB]), span.call(ok[SEG_BC])])
	quit(0)
