# 絵の通り道のテスト: ロボと敵(blob・urchin)のシートが共通 §5.3 の形で読め、動き・コマの数・印・足元の点が合う。色の表が palette.py と同じ。
# 奥の背景: 層の絵が読め、1 枚が穴の幅で 1 画面ぶんの高さになり、ずらし方が 0 以上 1 周未満に収まる。
# 写し元: knock-chain の tests/test_art.gd(コミット 242bcba)。調べる物をこのゲームのロボと奥の背景にした。
extends "res://tests/suite.gd"

const B := preload("res://core/balance.gd")
const Sprites := preload("res://ui/sprites.gd")
const Actor := preload("res://ui/actor.gd")
const Kit := preload("res://ui/kit.gd")
const DeepView := preload("res://ui/deep_view.gd")


func test_robot_sheet_loads() -> bool:
	var s := Sprites.load_sheet("robot")
	ok(not s.is_empty(), "robot のシートを読めない")
	if s.is_empty():
		return true
	var f: SpriteFrames = s["frames"]
	for anim: String in ["roll", "jump", "stomp", "idle", "dive", "hurt"]:  # FR-20 のロボの動き
		ok(f.has_animation(anim), "動き %s が無い" % anim)
		ok(f.get_frame_count(anim) >= 2, "動き %s のコマが少ない" % anim)
	eq(f.get_animation_loop("roll"), true, "転がるは繰り返す")
	eq(f.get_animation_loop("idle"), true, "待機は繰り返す")
	eq(f.get_animation_loop("dive"), true, "急降下は繰り返す")
	eq(f.get_animation_loop("hurt"), false, "被弾は繰り返さない")
	eq(f.get_animation_loop("jump"), false, "跳ぶは繰り返さない")
	eq(f.get_animation_loop("stomp"), false, "踏むは繰り返さない")
	eq(float(s["scale"]), 0.5, "2 倍で描いて半分で出す(共通 §5.2)")
	return true


func test_sheet_counts_match_json() -> bool:
	for thing: String in ["robot", "deep_far", "deep_mid", "blob", "urchin"]:
		var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites/%s.json" % thing))
		var s := Sprites.load_sheet(thing)
		for anim: String in doc["animations"]:
			eq(s["frames"].get_frame_count(anim), doc["animations"][anim]["frames"].size(), "%s/%s のコマの数" % [thing, anim])
	return true


func test_enemy_sheets() -> bool:
	const Main := preload("res://ui/dive_view.gd")
	for kind: String in Main.ENEMY_ANIM:
		var s := Sprites.load_sheet(kind)
		ok(not s.is_empty(), "%s のシートを読めない" % kind)
		if s.is_empty():
			continue
		var anim: String = Main.ENEMY_ANIM[kind]
		ok(s["frames"].has_animation(anim) and s["frames"].get_animation_loop(anim), "%s の %s は繰り返す" % [kind, anim])
		eq(float(s["scale"]), 0.5, "%s は 2 倍で描いて半分で出す" % kind)
	return true


func test_marks() -> bool:
	var s := Sprites.load_sheet("robot")
	for pair: Array in [["stomp", "stomp"], ["jump", "launch"]]:
		var found := 0
		for m: Array in s["marks"][pair[0]]:
			if pair[1] in m:
				found += 1
		eq(found, 1, "%s の印 %s はちょうど 1 コマ" % pair)
	return true


func test_actor_stands_on_pivot() -> bool:
	var s := Sprites.load_sheet("robot")
	var right: AnimatedSprite2D = Actor.new()
	var left: AnimatedSprite2D = Actor.new()
	right.setup(s, "roll", 1)
	left.setup(s, "roll", -1)
	var p: Vector2 = s["pivots"]["roll"][0]
	var w: float = s["size"]["roll"][0].x
	eq(right.offset, -p, "右向きの足元")
	eq(left.offset, Vector2(-(w - p.x), -p.y), "左向きは足元の点も左右を返す")
	right.free()
	left.free()
	return true


func test_palette_matches_art_src() -> bool:
	var text := FileAccess.get_file_as_string("res://art_src/palette.py")
	ok(not text.is_empty(), "art_src/palette.py を読めない")
	var re := RegEx.create_from_string("\"(\\w+)\":\\s*\"(#[0-9A-Fa-f]{6})\"")
	var py := {}
	for m in re.search_all(text):
		py[m.get_string(1)] = m.get_string(2).to_upper()
	eq(py, Kit.PALETTE, "palette.py と ui/kit.gd の色")
	return true


func test_deep_layers_fill_one_screen() -> bool:
	eq(B.DEEP_PARALLAX.size(), DeepView.LAYERS.size(), "層の速さの数")
	eq(B.DEEP_ALPHA.size(), DeepView.LAYERS.size(), "層の不透明度の数")
	for n: String in DeepView.LAYERS:
		var tex := load("res://assets/sprites/%s.png" % n) as Texture2D
		ok(tex != null, "層 %s の絵を読めない" % n)
		if tex != null:
			eq(DeepView.layer_height(tex.get_size()), B.VIEW_H, "層 %s は穴の幅で 1 画面ぶん" % n)
	return true


func test_layer_offset_wraps() -> bool:
	eq(DeepView.layer_offset(0.0, 0.3, 720.0), 0.0, "深さ 0")
	eq(DeepView.layer_offset(1200.0, 0.3, 720.0), 360.0, "遠い層は深さ 1200 で半周")
	eq(DeepView.layer_offset(1200.0, 0.6, 720.0), 0.0, "近い層は深さ 1200 で 1 周")
	for d in range(-3000, 30000, 137):
		var o := DeepView.layer_offset(float(d), 0.6, 720.0)
		if o < 0.0 or o >= 720.0:
			errors.append("深さ %d で範囲の外: %f" % [d, o])
			break
	return true
