# 記録(data/replays/<名前>.json)の区画を横に並べた地図に、記録で通ったロボの道すじと、踏んだ・急降下で倒した所を重ねた画像を書く。
# Image の合成で作る物で、実際の画面ではない。壁は灰、足場は黄土、壊せる床は茶(割れたら暗く)、とげの床は桃。敵は種類ごとの色の箱(下の COLORS)。
# 道すじは白(急降下中は黄)、踏んだ所は緑の点、急降下で倒した所は黄の点、被弾は赤の点、jelly で跳ねた所は水色の点。
# 実行: python tools/gd.py run res://tools/chunk_map.gd docs/phase2-chunks.png p2_bats,p2_shells,...(記録を省くと area1)
extends SceneTree

const B := preload("res://core/balance.gd")
const World := preload("res://core/world.gd")
const Replay := preload("res://core/replay.gd")
const K := 0.75  # 縮める倍率
const GAP := 12
const COLORS := {"blob": "#7FC8A9", "urchin": "#E0506E", "bat": "#8E6BD8", "shell": "#4FA3C8", "jelly": "#FF8CC0", "turret": "#8A93A0"}
const TILE_COLORS := {"#": "#6A5E86", "-": "#C9A46A", "x": "#7A6A58", "*": "#F2B8C6"}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := ProjectSettings.globalize_path("res://" + (args[0] if args.size() > 0 else "docs/phase1-chunks.png"))
	var names: Array = Array(args[1].split(",")) if args.size() > 1 else ["area1"]
	var t := float(B.TILE_PX)
	var cw := int(B.SHAFT_W * K)
	var ch := int(B.CHUNK_ROWS * t * K)
	var worlds: Array = []
	var total := 0
	for n: String in names:
		var w := Replay.world_of(Replay.load_replay(n))
		worlds.append(w)
		total += w.names.size()
	var img := Image.create(total * cw + (total - 1) * GAP, ch, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.6, 0.6, 0.65))
	var base := 0
	for wi in worlds.size():
		var w: World = worlds[wi]
		var n := w.names.size()
		var b0 := base
		var at := func(p: Vector2) -> Vector2i:  # 穴の座標 → 画像の座標(区画ごとに横へずらす)
			var k := clampi(floori(p.y / (B.CHUNK_ROWS * t)), 0, n - 1)
			return Vector2i(int((b0 + k) * (cw + GAP) + p.x * K), int((p.y - k * B.CHUNK_ROWS * t) * K))
		for k in n:
			img.fill_rect(Rect2i((base + k) * (cw + GAP), 0, cw, ch), Color("#12101A"))
		for r in w.tiles.rows.size():
			for c in B.CHUNK_COLS:
				var cell := w.tiles.cell(c, r)
				if TILE_COLORS.has(cell):
					var hgt := ceili(t * K) if cell != "-" else 4
					img.fill_rect(Rect2i(at.call(Vector2(c * t, r * t + 0.5)), Vector2i(ceili(t * K), hgt)), Color(TILE_COLORS[cell]))
		for e in w.enemies:
			var box: Rect2 = e.box()
			img.fill_rect(Rect2i(at.call(box.position + Vector2(0, 0.5)), Vector2i(box.size * K)), Color(COLORS[e.kind]))
		for inp: Dictionary in Replay.expand(Replay.load_replay(names[wi]).get("inputs", [])):
			w.step(inp)
			var p: Vector2i = at.call(w.robot.pos - Vector2(0, B.ROBOT_H / 2))
			img.fill_rect(Rect2i(p, Vector2i(2, 2)), Color("#F4D23C") if w.robot.diving else Color(1, 1, 1, 0.8))
			for e: Dictionary in w.events():
				var mark: String = {"stomp": "#3CF07A", "dive_kill": "#F4D23C", "bounce": "#7FF5FF"}.get(e["type"], "")
				var q := Vector2i.ZERO
				if mark != "":
					q = at.call(Vector2(e["enemy"]["pos"][0], e["enemy"]["pos"][1] - 14))
				elif e["type"] == "hurt":
					mark = "#FF4B5C"
					q = at.call(w.robot.pos - Vector2(0, B.ROBOT_H / 2))
				elif e["type"] == "break_floor":
					for cell: Array in e["cells"]:
						img.fill_rect(Rect2i(at.call(Vector2(cell[0] * t, cell[1] * t + 0.5)), Vector2i(ceili(t * K), ceili(t * K))), Color("#3A3028"))
				if mark != "":
					img.fill_rect(Rect2i(q - Vector2i(5, 5), Vector2i(10, 10)), Color(mark))
			if w.state() != "playing":
				break
		base += n
	var err := img.save_png(out)
	print("CHUNK_MAP %s %s" % [out.get_file(), "OK" if err == OK else "NG %d" % err])
	quit(0 if err == OK else 1)
