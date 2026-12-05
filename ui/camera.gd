# カメラ(D-8・FR-16): ロボを画面の上から 30% に置き、落ちる速さに応じて下を多く見せる(上向きの速さは使わない)。
# 狙いの位置は snapshot からの純粋な関数。踏んだ瞬間に狙いが跳ぶので、なめらかに追う。揺れはここに入れない(fx.gd)。
extends RefCounted

const B := preload("res://core/balance.gd")


## 画面の上端に来る穴の y(穴の座標)。穴の頭より上は見せない。ロボは画面の上から CAMERA_MIN_TOP より上へ行かない。
static func target(robot_y: float, vel_y: float) -> float:
	var look := minf(maxf(vel_y, 0.0) * B.CAMERA_LOOK_MUL, B.VIEW_H * B.CAMERA_TOP_RATIO - B.CAMERA_MIN_TOP)
	return maxf(robot_y - B.VIEW_H * B.CAMERA_TOP_RATIO + look, 0.0)


## 今の位置から狙いへ dt 秒ぶん寄せる。
static func follow(cur: float, goal: float, dt: float) -> float:
	return cur + (goal - cur) * (1.0 - exp(-B.CAMERA_FOLLOW * dt))
