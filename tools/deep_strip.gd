# 奥の背景の層を深さを変えて重ねた 1280×720 の画面を 6 枚作り、穴の所(x = 360〜920)を等倍で切り出して 3×2 に並べた確認画像を書く(仕様書 §8.1)。
# Image の合成で作る物で、実際の描画(窓)ではない。層のずらし方は ui/deep_view.gd と同じ関数、値は balance.gd。ロボを上から 30% に重ねる。
# 実行: python tools/gd.py run res://tools/deep_strip.gd docs/phase0-deep.png
extends SceneTree

const B := preload("res://core/balance.gd")
const Kit := preload("res://ui/kit.gd")
const DeepView := preload("res://ui/deep_view.gd")
# 遠い層の継ぎ目が 1200、近い層の継ぎ目が 600 で穴の真ん中に来る(継ぎ目が見えないかを確かめる)
const DEPTHS := [0.0, 300.0, 600.0, 900.0, 1200.0, 1500.0]  # 左上から右へ、2 段目へ
const GAP := 8


func _png(name: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/sprites/%s.png" % name))
	if img != null:
		img.convert(Image.FORMAT_RGBA8)
	return img


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := ProjectSettings.globalize_path("res://" + (args[0] if args.size() > 0 else "docs/phase0-deep.png"))
	var w := int(B.SHAFT_W)
	var layers: Array[Image] = []
	var heights: Array[int] = []
	for i in DeepView.LAYERS.size():
		var img := _png(DeepView.LAYERS[i])
		if img == null:
			print("層の絵を読めない: ", DeepView.LAYERS[i])
			quit(1)
			return
		var h := int(DeepView.layer_height(Vector2(img.get_size())))
		img.resize(w, h, Image.INTERPOLATE_LANCZOS)
		var a: float = B.DEEP_ALPHA[i]
		for y in h:
			for x in w:
				var c := img.get_pixel(x, y)
				c.a *= a
				img.set_pixel(x, y, c)
		layers.append(img)
		heights.append(h)
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites/robot.json"))
	var fr: Dictionary = doc["animations"]["roll"]["frames"][0]
	var sheet := _png("robot")
	var robot := sheet.get_region(Rect2i(int(fr["x"]), int(fr["y"]), int(fr["w"]), int(fr["h"])))
	var k: float = doc["scale"]
	robot.resize(int(fr["w"] * k), int(fr["h"] * k), Image.INTERPOLATE_LANCZOS)
	var foot := Vector2(B.SHAFT_X + B.SHAFT_W / 2, B.VIEW_H * B.CAMERA_TOP_RATIO) - Vector2(fr["pivot"][0], fr["pivot"][1]) * k

	var grid := Image.create(3 * w + 2 * GAP, 2 * int(B.VIEW_H) + GAP, false, Image.FORMAT_RGBA8)
	grid.fill(Color(0.6, 0.6, 0.65))
	for n in DEPTHS.size():
		var screen := Image.create(1280, int(B.VIEW_H), false, Image.FORMAT_RGBA8)
		screen.fill(Kit.color("band"))
		screen.fill_rect(Rect2i(int(B.SHAFT_X), 0, w, int(B.VIEW_H)), Kit.color("shaft_bg"))
		for i in layers.size():
			var y := -int(round(DeepView.layer_offset(DEPTHS[n], B.DEEP_PARALLAX[i], heights[i])))
			while y < B.VIEW_H:
				screen.blend_rect(layers[i], Rect2i(0, 0, w, heights[i]), Vector2i(int(B.SHAFT_X), y))
				y += heights[i]
		screen.blend_rect(robot, Rect2i(Vector2i.ZERO, robot.get_size()), Vector2i(foot.round()))
		grid.blit_rect(screen, Rect2i(int(B.SHAFT_X), 0, w, int(B.VIEW_H)), Vector2i((w + GAP) * (n % 3), (int(B.VIEW_H) + GAP) * (n / 3)))
	var err := grid.save_png(out)
	print("DEEP_STRIP %s %s" % [out.get_file(), "OK" if err == OK else "NG %d" % err])
	quit(0 if err == OK else 1)
