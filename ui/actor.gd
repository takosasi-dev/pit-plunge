# シートの絵を足元の点で立たせる AnimatedSprite2D。ノードの位置 = 足元。左向きは flip_h(足元の点も左右を返す)。
# 印(marks)の付いたコマに入ると mark を出す(演出の時刻合わせ用)。
# 写し元: knock-chain の ui/actor.gd(コミット 39fae28)。止めるコマが変わった時も切り替えるようにした。
extends AnimatedSprite2D

signal mark(name: String)

var sheet: Dictionary = {}
var frames_seen := 0  # コマが切り替わった回数(--smoke で「動いた」を確かめる)
var _held := false


func setup(data: Dictionary, anim: String, facing: int = 1) -> void:
	sheet = data
	sprite_frames = data["frames"]
	centered = false
	scale = Vector2.ONE * float(data["scale"])
	flip_h = facing < 0
	frame_changed.connect(_on_frame_changed)
	play(anim)
	_place()


## 動きと向きを変える。frame_index を渡すとそのコマから、hold が真ならそのコマで止める。同じ動きを続ける時は流れを切らない。
func show_anim(anim: String, facing: int, frame_index: int = 0, hold: bool = false) -> void:
	flip_h = facing < 0
	if anim != animation or hold != _held or (hold and frame != frame_index):
		play(anim)
		frame = frame_index
		if hold:
			pause()
		_held = hold
	_place()


func _on_frame_changed() -> void:
	frames_seen += 1
	_place()
	for m: String in sheet["marks"][animation][frame]:
		mark.emit(m)


func _place() -> void:
	var pivot: Vector2 = sheet["pivots"][animation][frame]
	var size: Vector2 = sheet["size"][animation][frame]
	offset = Vector2(-(size.x - pivot.x) if flip_h else -pivot.x, -pivot.y)
