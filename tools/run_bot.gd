# 種で組んだ区域 1(12 区画)を、自動で探した入力の列で通す(記録を作る・区画を実際の動きで通せるか見る道具。窓なし)。
# 最初の 3 区画は記録 area1 の入力。その後は「今の world を写し、ためしの 1〜2 押し + 何も押さない待ちを流して、一番深く落ちた押し方を採る(被弾は深さから引く)」をくり返す。
# python tools/gd.py run res://tools/run_bot.gd [--seeds 1-20] [--write]   --write は種 42 を data/replays/smoke_area1.json へ。--chunks pool で候補を 1 枚ずつ(急降下 0 で入る)。最後に BOT_OK か BOT_NG。
extends SceneTree

const B := preload("res://core/balance.gd")
const World := preload("res://core/world.gd")
const Replay := preload("res://core/replay.gd")
const Rng := preload("res://core/rng.gd")
const Robot := preload("res://core/robot.gd")
const Tiles := preload("res://core/tiles.gd")

const KEYS := ["", "L", "R", "J", "LJ", "RJ", "S", "LS", "RS", "D", "DS", "LDS", "RDS"]
const TRIES := 60  # 1 回の 1 押しで試す数
const STEPS := 60  # 1 区画で 1 押しを決める回数の上限
const SEG_LEN := [4, 48]  # 1 押しの長さ(tick)
const LOOK := 90  # 1 押しの後に何も押さずに待って、どこまで落ちるかを見る tick
const HURT_COST := 2000.0  # 被弾した手の深さから引く(ほかに手が無い時だけ選ぶ。体力 2 以上が残る時だけ)
const CHUNK_PX := B.CHUNK_ROWS * B.TILE_PX
const DUMMY := {"version": 1, "name": "dummy", "area": 2, "fixed_index": null, "top_open": [4, 9], "bottom_open": [4, 9],
	"rows": ["##############"], "enemies": []}


## world を丸ごと写す(道具だけで使う。core の変数を全部たどって複製する。区域の並べ方 _layout は読むだけなので共有)。
static func clone(v: Variant) -> Variant:
	match typeof(v):
		TYPE_OBJECT:
			return _clone_obj(v)
		TYPE_ARRAY:
			return (v as Array).map(func(x: Variant) -> Variant: return clone(x))
		TYPE_DICTIONARY:
			var d := {}
			for k: Variant in v:
				d[k] = clone(v[k])
			return d
		TYPE_PACKED_STRING_ARRAY:
			return (v as PackedStringArray).duplicate()
	return v


static func _clone_obj(o: Object) -> Object:
	if o == null:
		return null
	var s: Script = o.get_script()
	var c: Object
	if s == World:
		c = World.new(0, "normal", [DUMMY])
	elif s == Robot:
		c = Robot.new(Vector2.ZERO)
	elif s == Tiles:
		c = Tiles.new(PackedStringArray())
	elif s == Rng:
		c = Rng.new(1)
	else:
		c = s.new()
	for p: Dictionary in o.get_property_list():
		if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var n: String = p["name"]
			c.set(n, o.get(n) if n == "_layout" else clone(o.get(n)))
	return c


static func step(w: World, inp: Dictionary) -> void:
	w.step(inp)
	w.events()


## 区画 k の下(goal)まで落ちる続きを探す。[続きの入力, 減った体力] か、見つからなければ空。w はその分だけ進める。
static func search(w: World, k: int, rng: Rng) -> Array:
	var goal := (k + 1) * CHUNK_PX + B.TILE_PX / 2.0
	var hp0 := w.robot.hp
	var out: Array = []
	for n in STEPS:
		var best: Array = []
		var best_score := -INF
		for t in TRIES:
			var seg: Array = []  # 1〜2 押し(「まっすぐ落ちてから左へ」のような 2 手を見られるように)
			for s in 1 + rng.range_int(2):
				var one := Replay.input_of(KEYS[rng.range_int(KEYS.size())])
				for i in SEG_LEN[0] + rng.range_int(SEG_LEN[1] - SEG_LEN[0]):
					seg.append(one)
			var c: World = clone(w)
			var deepest := c.robot.pos.y
			var reached := -1
			var plan := seg.duplicate()
			for i in LOOK:
				plan.append(Replay.input_of(""))
			for i in plan.size():
				step(c, plan[i])
				if c.state() == "down" or c.robot.hp < 2:
					deepest = -INF
					break
				deepest = maxf(deepest, c.robot.pos.y)
				if c.robot.pos.y >= goal or c.state() == "rest":
					reached = i
					break
			var score := deepest - HURT_COST * (hp0 - c.robot.hp)
			if reached >= 0 and c.robot.hp == hp0:  # 被弾せずに着いた: そこまでを採って終わり
				for i in reached + 1:
					step(w, plan[i])
				out.append_array(plan.slice(0, reached + 1))
				return [out, 0]
			if score > best_score:
				best_score = score
				best = seg
		if best.is_empty():
			return []
		for inp: Dictionary in best:
			step(w, inp)
		out.append_array(best)
		if w.robot.pos.y >= goal or w.state() == "rest":
			return [out, hp0 - w.robot.hp]
	return []


## 入力の列 → 記録の inputs([[回数, "文字"], ...])。
static func pack(inputs: Array) -> Array:
	var out: Array = []
	for inp: Dictionary in inputs:
		var k := ("L" if inp["move"] < 0 else "") + ("R" if inp["move"] > 0 else "") + ("D" if inp["down"] else "") \
			+ ("J" if inp["jump"] else "") + ("S" if inp["stomp"] else "")
		if not out.is_empty() and out[-1][1] == k:
			out[-1][0] += 1
		else:
			out.append([1, k])
	return out


## 種 1 つを通す。{ok, inputs, names, hurt, world}。
static func run_seed(seed_value: int) -> Dictionary:
	var names: Array = World.new(seed_value).names
	var rng := Rng.new(seed_value * 7919 + 1)
	# 最初の 3 区画(固定)は記録 area1 の入力で、区画 3 を抜けた所まで
	var prefix: Array = []
	var w := Replay.world_of({"seed": seed_value, "chunks": names})
	for inp: Dictionary in Replay.expand(Replay.load_replay("area1")["inputs"]):
		step(w, inp)
		prefix.append(inp)
		if w.robot.pos.y >= 3 * CHUNK_PX + B.TILE_PX / 2.0:
			break
	print("  区画 0〜2(area1): %d tick 位置 (%.0f, %.0f)" % [prefix.size(), w.robot.pos.x, w.robot.pos.y])
	var hurt := 0
	for k in range(3, names.size()):
		var found := search(w, k, rng)
		if found.is_empty():
			return {"ok": false, "inputs": prefix, "names": names, "hurt": hurt, "stuck": k}
		prefix.append_array(found[0])
		hurt += int(found[1])
		print("  区画 %d %s: +%d tick 体力 %d 位置 (%.0f, %.0f)" % [k, names[k], found[0].size(), w.robot.hp, w.robot.pos.x, w.robot.pos.y])
	for i in 60:  # 休み部屋まで落ちきる
		prefix.append(Replay.input_of(""))
		if w.state() == "playing":
			step(w, prefix[-1])
	# 写しで進めた結果と、頭から流し直した結果が同じか(写しが正しいかの確かめ)
	var end := Replay.world_of({"seed": seed_value, "chunks": names})
	for inp: Dictionary in prefix:
		step(end, inp)
		if end.state() != "playing":
			break
	var same := JSON.stringify(end.snapshot()) == JSON.stringify(w.snapshot())
	if not same:
		print("  写しで進めた結果と、流し直した結果が違う")
	return {"ok": end.state() == "rest" and same, "inputs": prefix, "names": names, "hurt": hurt, "world": end}



## 区画を 1 枚だけ積んで(急降下 0・体力満タンで上の口から入る)通せるか。--chunks a1_x,a1_y か --chunks pool(候補を全部)。
func _chunks_alone(list: Array) -> void:
	var bad := 0
	for n: String in list:
		var w := Replay.world_of({"seed": 1, "chunks": [n]})
		var r := search(w, 0, Rng.new(n.hash() & 0xFFFF))
		var ok := not r.is_empty()
		print("BOT chunk=%s ok=%s hurt=%s ticks=%s dives_left=%d" % [n, ok, r[1] if ok else "-", r[0].size() if ok else "-", w.robot.dives])
		bad += 0 if ok else 1
	print("BOT_OK %d/%d" % [list.size() - bad, list.size()] if bad == 0 else "BOT_NG %d/%d" % [list.size() - bad, list.size()])
	quit(0 if bad == 0 else 1)


func _initialize() -> void:
	var args := Array(OS.get_cmdline_user_args())
	var ci := args.find("--chunks")
	if ci >= 0 and ci + 1 < args.size():
		var list: Array = Array(args[ci + 1].split(","))
		if list == ["pool"]:
			list = preload("res://core/chunk_store.gd").area_def(1)["pool"]
		_chunks_alone(list)
		return
	var from := 42
	var to := 42
	var i := args.find("--seeds")
	if i >= 0 and i + 1 < args.size():
		var p: PackedStringArray = args[i + 1].split("-")
		from = p[0].to_int()
		to = p[1].to_int() if p.size() > 1 else from
	var passed := 0
	for s in range(from, to + 1):
		var t0 := Time.get_ticks_msec()
		var r := run_seed(s)
		var w: World = r.get("world")
		print("BOT seed=%d ok=%s hurt=%d ticks=%d max_combo=%d gems=%d kills=%d %s(%d ms)%s" % [s, r["ok"], r["hurt"], r["inputs"].size(),
			w.max_combo if w else 0, w.gems_total if w else 0, w.kills if w else 0, ",".join(r["names"].slice(3)), Time.get_ticks_msec() - t0,
			"" if r["ok"] else " stuck=%s" % r.get("stuck", "?")])
		if r["ok"]:
			passed += 1
		if r["ok"] and "--write" in args and s == 42:
			# 形はほかの記録と同じ(区画は 1 行、入力は 10 個ずつの行)
			var segs := pack(r["inputs"]).map(func(sg: Array) -> String: return "[%d, \"%s\"]" % [sg[0], sg[1]])
			var lines: Array = []
			for j in range(0, segs.size(), 10):
				lines.append("  " + ", ".join(segs.slice(j, j + 10)))
			var text := "{\n \"version\": 1,\n \"note\": \"種 42 の区域 1(12 区画)を通す。tools/run_bot.gd が探した入力(最初の 3 区画は area1)。--smoke のいつもの潜りが流す\",\n"
			text += " \"seed\": 42,\n \"chunks\": %s,\n \"inputs\": [\n%s\n ],\n" % [JSON.stringify(r["names"]).replace("\",\"", "\", \""), ",\n".join(lines)]
			text += " \"expect\": {\"stomp\": 3, \"dive_kill\": 1, \"best_bank\": 3, \"area_clear\": 1, \"gem\": 1}\n}\n"
			var f := FileAccess.open("res://data/replays/smoke_area1.json", FileAccess.WRITE)
			f.store_string(text)
			f.close()
			print("WROTE data/replays/smoke_area1.json")
	print("BOT_OK %d/%d" % [passed, to - from + 1] if passed == to - from + 1 else "BOT_NG %d/%d" % [passed, to - from + 1])
	quit(0 if passed == to - from + 1 else 1)
