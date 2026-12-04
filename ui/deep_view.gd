# 穴の中(仕様書 §9.4 の x = 360〜920)の地と、奥の背景の層を描く。層は縦に繰り返す絵で、深さに層ごとの速さ(視差)を掛けて流す。
# 速さと不透明度は balance.gd の DEEP_PARALLAX・DEEP_ALPHA(LAYERS と同じ順)。層の絵は assets/sprites/<層>.png(Blender の 1 コマ)。
extends Node2D

const B := preload("res://core/balance.gd")
const Kit := preload("res://ui/kit.gd")
const LAYERS := ["deep_far", "deep_mid"]  # 奥から

var depth := 0.0  # 穴の頭からの深さ(px)。増えると層は上へ流れる
var textures: Array[Texture2D] = []


func _ready() -> void:
	for n: String in LAYERS:
		textures.append(load("res://assets/sprites/%s.png" % n) as Texture2D)


## 層の絵の上端を、穴の上端からどれだけ上へずらすか(0 以上 period 未満)。
static func layer_offset(depth_px: float, parallax: float, period: float) -> float:
	return fposmod(depth_px * parallax, period)


## 画面での層の高さ(穴の幅に合わせて縮めた高さ。2 倍で描いた絵なら 1 画面ぶん)。
static func layer_height(tex_size: Vector2) -> float:
	return B.SHAFT_W * tex_size.y / tex_size.x


func set_depth(d: float) -> void:
	depth = d
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(B.SHAFT_X, 0, B.SHAFT_W, B.VIEW_H), Kit.color("shaft_bg"))
	for i in textures.size():
		var tex := textures[i]
		if tex == null:
			continue
		var h := layer_height(tex.get_size())
		var y := -layer_offset(depth, B.DEEP_PARALLAX[i], h)
		while y < B.VIEW_H:
			draw_texture_rect(tex, Rect2(B.SHAFT_X, y, B.SHAFT_W, h), false, Color(1, 1, 1, B.DEEP_ALPHA[i]))
			y += h
