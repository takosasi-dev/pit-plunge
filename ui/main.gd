# Phase 0 の画面: 真ん中の穴に奥の背景の層を流し、Blender で描いたロボの 転がる・跳ぶ・踏む をシートから読んで動かす(左向きも 1 体)。
# --smoke: 1 秒後に、全員のコマが進んだ・層の絵が全部読めた・穴が流れたかを確かめて終わる(SMOKE_OK と終了コード 0、でなければ 1)。
# 写し元: knock-chain の ui/main.gd(コミット 242bcba)。画面の割り付け(左右の帯と穴)と奥の背景をこのゲームの物にした。
extends Node2D

const B := preload("res://core/balance.gd")
const S := preload("res://core/strings.gd")
const Kit := preload("res://ui/kit.gd")
const Sprites := preload("res://ui/sprites.gd")
const Actor := preload("res://ui/actor.gd")
const DeepView := preload("res://ui/deep_view.gd")
const FLOOR_Y := 420.0

var deep: DeepView
var actors: Array = []
var marks_seen := 0


func _ready() -> void:
	deep = DeepView.new()
	add_child(deep)
	var band_w := B.SHAFT_X
	_label(S.TITLE, Vector2(0, 80), band_w, 48)
	_label(S.SUBTITLE, Vector2(0, 150), band_w, 20)
	_label(S.PHASE0_NOTE, Vector2(B.SHAFT_X + B.SHAFT_W + 20, 300), band_w - 40, 18)
	var sheet := Sprites.load_sheet("robot")
	if sheet.is_empty():
		_label(S.NO_SHEET % "robot", Vector2(B.SHAFT_X, 360), B.SHAFT_W, 20)
	else:
		var row := [["roll", 1], ["roll", -1], ["jump", 1], ["stomp", 1]]
		for i in row.size():
			var x := B.SHAFT_X + B.SHAFT_W * (i + 1) / (row.size() + 1)
			var a: AnimatedSprite2D = Actor.new()
			a.position = Vector2(x, FLOOR_Y)
			add_child(a)
			a.setup(sheet, row[i][0], row[i][1])
			a.mark.connect(func(_m: String) -> void: marks_seen += 1)
			a.animation_finished.connect(a.play)  # 繰り返さない動きも見本として繰り返す
			actors.append(a)
			var text: String = S.ANIM_LABELS[row[i][0]] + (S.LEFT_SUFFIX if row[i][1] < 0 else "")
			_label(text, Vector2(x - 70, FLOOR_Y + 16), 140, 16)
	if "--smoke" in OS.get_cmdline_user_args() or "--smoke" in OS.get_cmdline_args():
		get_tree().create_timer(B.SMOKE_SECONDS).timeout.connect(_smoke_end)


func _process(delta: float) -> void:
	deep.set_depth(deep.depth + B.PHASE0_FALL_SPEED * delta)


func _draw() -> void:
	draw_rect(Rect2(0, 0, B.SHAFT_X, B.VIEW_H), Kit.color("band"))
	draw_rect(Rect2(B.SHAFT_X + B.SHAFT_W, 0, 1280 - B.SHAFT_X - B.SHAFT_W, B.VIEW_H), Kit.color("band"))


func _label(text: String, pos: Vector2, width: float, size: int) -> void:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = Vector2(width, size * 1.5)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	add_child(l)


func _smoke_end() -> void:
	var moved := actors.filter(func(a: AnimatedSprite2D) -> bool: return a.frames_seen > 0).size()
	var layers: int = deep.textures.filter(func(t: Texture2D) -> bool: return t != null).size()
	var ok := not actors.is_empty() and moved == actors.size() and layers == DeepView.LAYERS.size() and deep.depth > 0.0
	print("SMOKE actors=%d moved=%d marks=%d layers=%d depth=%.0f" % [actors.size(), moved, marks_seen, layers, deep.depth])
	if ok:
		print("SMOKE_OK")
	get_tree().quit(0 if ok else 1)
