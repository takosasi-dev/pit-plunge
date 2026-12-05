# 区域 1 の最初の 3 区画を横に並べた地図に、記録(data/replays/area1.json)で通ったロボの道すじと、踏んだ・急降下で倒した所を重ねた画像を書く。
# Image の合成で作る物で、実際の画面ではない。壁は灰、blob は緑、urchin は赤、道すじは白(急降下中は黄)、踏んだ所は緑の点、急降下で倒した所は黄の点。
# 実行: python tools/gd.py run res://tools/chunk_map.gd docs/phase1-chunks.png
extends SceneTree

const B := preload("res://core/balance.gd")
const World := preload("res://core/world.gd")
const Replay := preload("res://core/replay.gd")
const K := 0.75  # 縮める倍率
const GAP := 12


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := ProjectSettings.globalize_path("res://" + (args[0] if args.size() > 0 else "docs/phase1-chunks.png"))
	var rec := Replay.load_replay("area1")
	var w := World.new(int(rec["seed"]))
	var t := float(B.TILE_PX)
	var cw := int(B.SHAFT_W * K)
	var ch := int(B.CHUNK_ROWS * t * K)
	var n := w.names.size()
	var img := Image.create(n * cw + (n - 1) * GAP, ch, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.6, 0.6, 0.65))
	var at := func(p: Vector2) -> Vector2i:  # 穴の座標 → 画像の座標(区画ごとに横へずらす)
		var k := clampi(floori(p.y / (B.CHUNK_ROWS * t)), 0, n - 1)
		return Vector2i(int(k * (cw + GAP) + p.x * K), int((p.y - k * B.CHUNK_ROWS * t) * K))
	for k in n:
		img.fill_rect(Rect2i(k * (cw + GAP), 0, cw, ch), Color("#12101A"))
	for r in w.tiles.rows.size():
		for c in B.CHUNK_COLS:
			if w.tiles.solid(c, r):
				img.fill_rect(Rect2i(at.call(Vector2(c * t, r * t + 0.5)), Vector2i(ceili(t * K), ceili(t * K))), Color("#6A5E86"))
	for e in w.enemies:
		var box: Rect2 = e.box()
		img.fill_rect(Rect2i(at.call(box.position + Vector2(0, 0.5)), Vector2i(box.size * K)), Color("#7FC8A9") if e.kind == "blob" else Color("#E0506E"))
	for inp: Dictionary in Replay.expand(rec["inputs"]):
		w.step(inp)
		var p: Vector2i = at.call(w.robot.pos - Vector2(0, B.ROBOT_H / 2))
		img.fill_rect(Rect2i(p, Vector2i(2, 2)), Color("#F4D23C") if w.robot.diving else Color(1, 1, 1, 0.8))
		for e: Dictionary in w.events():
			if e["type"] == "stomp" or e["type"] == "dive_kill":
				var q: Vector2i = at.call(Vector2(e["enemy"]["pos"][0], e["enemy"]["pos"][1] - 14))
				img.fill_rect(Rect2i(q - Vector2i(5, 5), Vector2i(10, 10)), Color("#3CF07A") if e["type"] == "stomp" else Color("#F4D23C"))
		if w.state() != "playing":
			break
	var err := img.save_png(out)
	print("CHUNK_MAP %s %s" % [out.get_file(), "OK" if err == OK else "NG %d" % err])
	quit(0 if err == OK else 1)
