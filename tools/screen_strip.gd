# 記録(data/replays/area1.json)を流し、決めた tick の穴の中(奥の背景・壁・敵・ロボ)を Image で合成して 3×2 に並べた確認画像を書く。
# 窓を出せないので、実際の描画ではなく合成。字と演出(揺れ・光)は入れない。奥の背景の濃さが壁と敵の見やすさを邪魔しないかを見る用。
# 実行: python tools/gd.py run res://tools/screen_strip.gd docs/phase1-screens.png   ずらし方は ui/deep_view.gd、カメラは ui/camera.gd と同じ関数。
extends SceneTree

const B := preload("res://core/balance.gd")
const Kit := preload("res://ui/kit.gd")
const World := preload("res://core/world.gd")
const Replay := preload("res://core/replay.gd")
const DeepView := preload("res://ui/deep_view.gd")
const Camera := preload("res://ui/camera.gd")
const TICKS := [40, 230, 640, 800, 1110, 1130]  # 区画 1 の最初の踏む前・区画 1 の 2 体目・区画 2 の入口・連鎖の途中・区画 3 の急降下の前・倒した後
const GAP := 8


func _png(name: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/sprites/%s.png" % name))
	img.convert(Image.FORMAT_RGBA8)
	return img


## シートの 1 コマを半分に縮めて返す。[画像, 足元の点(縮めた後)]。
func _frame(thing: String, anim: String, i: int, flip: bool) -> Array:
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites/%s.json" % thing))
	var fr: Dictionary = doc["animations"][anim]["frames"][i]
	var k: float = doc["scale"]
	var img := _png(thing).get_region(Rect2i(int(fr["x"]), int(fr["y"]), int(fr["w"]), int(fr["h"])))
	img.resize(int(fr["w"] * k), int(fr["h"] * k), Image.INTERPOLATE_LANCZOS)
	var px: float = fr["pivot"][0]
	if flip:
		img.flip_x()
		px = float(fr["w"]) - px
	return [img, Vector2(px, float(fr["pivot"][1])) * k]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := ProjectSettings.globalize_path("res://" + (args[0] if args.size() > 0 else "docs/phase1-screens.png"))
	var w := int(B.SHAFT_W)
	var h := int(B.VIEW_H)
	var layers: Array[Image] = []
	for i in DeepView.LAYERS.size():
		var img := _png(DeepView.LAYERS[i])
		var lh := int(DeepView.layer_height(Vector2(img.get_size())))
		img.resize(w, lh, Image.INTERPOLATE_LANCZOS)
		for y in lh:
			for x in w:
				var c := img.get_pixel(x, y)
				c.a *= B.DEEP_ALPHA[i]
				img.set_pixel(x, y, c)
		layers.append(img)
	var rec := Replay.load_replay("area1")
	var world := World.new(int(rec["seed"]))
	var grid := Image.create(3 * w + 2 * GAP, 2 * h + GAP, false, Image.FORMAT_RGBA8)
	grid.fill(Color(0.6, 0.6, 0.65))
	var n := 0
	for inp: Dictionary in Replay.expand(rec["inputs"]):
		world.step(inp)
		world.events()
		if not world.tick in TICKS:
			continue
		var snap := world.snapshot()
		var r: Dictionary = snap["robot"]
		var cam := Camera.target(r["pos"][1], r["vel"][1])
		var screen := Image.create(w, h, false, Image.FORMAT_RGBA8)
		screen.fill(Kit.color("shaft_bg"))
		for i in layers.size():
			var lh := layers[i].get_height()
			var y := -int(round(DeepView.layer_offset(cam, B.DEEP_PARALLAX[i], lh)))
			while y < h:
				screen.blend_rect(layers[i], Rect2i(0, 0, w, lh), Vector2i(0, y))
				y += lh
		var t := B.TILE_PX
		for row in range(maxi(floori(cam / t), 0), mini(floori(cam / t) + 20, world.tiles.rows.size())):
			for c in B.CHUNK_COLS:
				if world.tiles.solid(c, row):
					var top := int(row * t - cam)
					screen.fill_rect(Rect2i(c * t, top, t, t), Kit.C_WALL)
					if not world.tiles.solid(c, row - 1):
						screen.fill_rect(Rect2i(c * t, top, t, 4), Kit.C_WALL_TOP)
		for e: Dictionary in snap["enemies_near"]:
			var f := _frame(e["kind"], "walk" if e["kind"] == "blob" else "idle", 0, int(e["dir"]) < 0)
			var img: Image = f[0]
			screen.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i((Vector2(e["pos"][0], e["pos"][1] - cam) - f[1]).round()))
		var anim: String = r["anim"] if r["anim"] in ["roll", "jump", "stomp", "idle", "dive", "hurt"] else "jump"
		var rf := _frame("robot", anim, 0, int(r["facing"]) < 0)
		var rimg: Image = rf[0]
		screen.blend_rect(rimg, Rect2i(Vector2i.ZERO, rimg.get_size()), Vector2i((Vector2(r["pos"][0], r["pos"][1] - cam) - rf[1]).round()))
		grid.blit_rect(screen, Rect2i(0, 0, w, h), Vector2i((w + GAP) * (n % 3), (h + GAP) * (n / 3)))
		n += 1
		if n == TICKS.size():
			break
	var err := grid.save_png(out)
	print("SCREEN_STRIP %s %d 枚 %s" % [out.get_file(), n, "OK" if err == OK else "NG %d" % err])
	quit(0 if err == OK and n == TICKS.size() else 1)
