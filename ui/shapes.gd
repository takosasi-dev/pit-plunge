# Phase 2 の「形だけ」の絵(_draw の図形): 足場・壊せる床・とげの床、敵 bat・shell・jelly・turret、turret の弾、宝石。作り込みは Phase 5(仕様書 §12)。
# 当たりは balance.gd の箱で、絵からは作らない(共通 §3)。ci は描く先(main の穴のノード)、pos は足元(箱の下の真ん中)、ms は画面の時計。
# 判定はしない(INV-2)。色は ui/kit.gd。
extends RefCounted

const B := preload("res://core/balance.gd")
const Kit := preload("res://ui/kit.gd")


static func _ellipse(c: Vector2, rx: float, ry: float, a0: float, a1: float, n: int = 16) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n + 1:
		var a := lerpf(a0, a1, float(i) / n)
		p.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return p


## 壁でないマス(足場「-」・壊せる床「x」・とげの床「*」)。(x, y) はマスの左上、t はマスの大きさ。
static func tile(ci: CanvasItem, ch: String, x: float, y: float, t: float) -> void:
	match ch:
		"-":  # 上の面にだけ立てる板
			ci.draw_rect(Rect2(x, y, t, 8), Kit.C_PLATFORM)
			ci.draw_rect(Rect2(x, y + 8, t, 2), Kit.C_LINE)
		"x":
			ci.draw_rect(Rect2(x, y, t, t), Kit.C_BREAK)
			ci.draw_rect(Rect2(x, y, t, 4), Kit.C_WALL_TOP.darkened(0.2))
			ci.draw_polyline(PackedVector2Array([Vector2(x + 5, y + 10), Vector2(x + 17, y + 22), Vector2(x + 13, y + 33)]), Kit.C_LINE, 2.0)
			ci.draw_polyline(PackedVector2Array([Vector2(x + 17, y + 22), Vector2(x + 33, y + 14)]), Kit.C_LINE, 2.0)
		"*":
			ci.draw_rect(Rect2(x, y + t * 0.55, t, t * 0.45), Kit.C_WALL)
			for i in 4:
				var x0 := x + i * t / 4
				ci.draw_colored_polygon(PackedVector2Array([Vector2(x0, y + t * 0.6), Vector2(x0 + t / 8, y + 4), Vector2(x0 + t / 4, y + t * 0.6)]), Kit.C_SPIKE)


## 敵(シートの無い種類)。dir が負なら左向き、sy は縦の縮み(足元が中心)、a は不透明度。
static func enemy(ci: CanvasItem, kind: String, pos: Vector2, dir: int, flipped: bool, warn: bool, ms: int, sy: float, a: float) -> void:
	var s: Array = B.ENEMY_SIZE[kind]
	var w := float(s[0])
	var h := float(s[1])
	ci.draw_set_transform(pos, 0.0, Vector2(-1.0 if dir < 0 else 1.0, sy))
	var mid := Vector2(0, -h / 2)
	match kind:
		"bat":
			var flap := sin(ms * 0.025) * 7.0
			for side: float in [-1.0, 1.0]:
				ci.draw_colored_polygon(PackedVector2Array([mid + Vector2(side * 6, -2), mid + Vector2(side * w * 0.62, -8 + flap),
					mid + Vector2(side * w * 0.45, 4)]), Color(Kit.C_BAT.darkened(0.25), a))
			ci.draw_circle(mid, h * 0.45, Color(Kit.C_BAT, a))
			ci.draw_circle(mid + Vector2(4, -2), 2.5, Color(Kit.C_TEXT, a))
		"shell":
			if flipped:  # ひっくり返った: 腹が上で足をばたつかせる
				ci.draw_colored_polygon(_ellipse(Vector2(0, -h * 0.35), w / 2, h * 0.65, 0.0, PI), Color(Kit.C_SHELL, a))
				ci.draw_rect(Rect2(-w / 2, -h * 0.4, w, 4), Color(Kit.C_SHELL_BELLY, a))
				for i in 3:
					var lx := -10.0 + i * 10.0
					ci.draw_line(Vector2(lx, -h * 0.4), Vector2(lx + sin(ms * 0.03 + i) * 4, -h * 0.85), Color(Kit.C_LINE, a), 2.0)
			else:
				ci.draw_colored_polygon(_ellipse(Vector2(0, -4), w / 2, h - 4, PI, TAU), Color(Kit.C_SHELL, a))
				ci.draw_rect(Rect2(-w / 2, -5, w, 5), Color(Kit.C_SHELL_BELLY, a))
				ci.draw_circle(Vector2(w / 2 - 2, -8), 5.0, Color(Kit.C_SHELL_BELLY, a))
				ci.draw_circle(Vector2(w / 2, -9), 1.6, Color(Kit.C_LINE, a))
		"jelly":
			ci.draw_colored_polygon(_ellipse(Vector2(0, -h * 0.45), w / 2, h * 0.55, PI, TAU), Color(Kit.C_JELLY, Kit.C_JELLY.a * a))
			for i in 4:
				var tx := -w * 0.36 + i * w * 0.24
				var wv := sin(ms * 0.012 + i * 1.3) * 3.0
				ci.draw_line(Vector2(tx, -h * 0.45), Vector2(tx + wv, -2), Color(Kit.C_JELLY, Kit.C_JELLY.a * a), 3.0)
		"turret":
			ci.draw_rect(Rect2(-w / 2, -h, w * 0.7, h), Color(Kit.C_TURRET, a))
			ci.draw_rect(Rect2(w * 0.1, -h * 0.62, w * 0.45, h * 0.24), Color(Kit.C_TURRET.darkened(0.3), a))
			var lit := warn and (ms / 70) % 2 == 0  # 予兆: 砲口が赤く点滅する
			ci.draw_circle(Vector2(w * 0.55, -h / 2), 5.0, Color(Kit.C_WARN if lit else Kit.C_LINE, a))
	ci.draw_set_transform(Vector2.ZERO)


## turret の弾。pos は弾の真ん中。
static func shot(ci: CanvasItem, pos: Vector2) -> void:
	ci.draw_circle(pos, B.SHOT_SIZE / 2 + 2, Kit.C_LINE)
	ci.draw_circle(pos, B.SHOT_SIZE / 2, Kit.C_SHOT)


## 宝石。pos は真ん中。まだ拾えない間は薄く出す。
static func gem(ci: CanvasItem, pos: Vector2, ready: bool, ms: int) -> void:
	var r := B.GEM_SIZE / 2
	var p := pos + Vector2(0, sin(ms * 0.006 + pos.x) * 2.0)
	var col := Color(Kit.C_GEM, 1.0 if ready else 0.45)
	var pts := PackedVector2Array([p + Vector2(0, -r), p + Vector2(r * 0.7, 0), p + Vector2(0, r), p + Vector2(-r * 0.7, 0)])
	ci.draw_colored_polygon(pts, col)
	pts.append(pts[0])
	ci.draw_polyline(pts, Kit.C_LINE, 1.5)
