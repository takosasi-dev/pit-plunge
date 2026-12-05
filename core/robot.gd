# ロボの動き: 左右(空中でも効く)・跳ぶ(地面から)・落ちる(上限 MAX_FALL)・急降下(空中で下 + 踏むボタンを押した瞬間、溜まりを 1 使う)。
# 位置は足元の点(当たりの箱の下の真ん中)。踏む・被弾・連鎖はここに書かない(stomp.gd・world.gd。INV-2)。
# 急降下はまっすぐ下へ DIVE_SPEED で落ち、着地で終わる。急降下の溜まりは 0〜DIVE_MAX(INV-5)。
extends RefCounted

const B := preload("res://core/balance.gd")
const Tiles := preload("res://core/tiles.gd")

var pos: Vector2
var vel := Vector2.ZERO
var facing := 1
var hp := B.PLAYER_HP
var invuln := 0
var dives := 0
var diving := false
var on_ground := false
var fall_vy := 0.0  # この tick の縦の動きに使った速さ(着地で 0 になる前の値。踏む判定が見る)
var bounced_off: Array = []  # 踏んで跳ねたが倒れていない敵の id(離れるまで痛くない。stomp.gd が使う)
var stomp_anim := 0
var hurt_anim := 0


func _init(start: Vector2) -> void:
	pos = start


## 1 tick 進める。edges は押した瞬間({"jump_pressed": bool, ...})。起きた事の列を返す(jump・dive_start・land)。
func step(input: Dictionary, edges: Dictionary, tiles: Tiles) -> Array:
	var out: Array = []
	var move: int = input["move"]
	if move != 0:
		facing = move
	if invuln > 0:
		invuln -= 1
	stomp_anim = maxi(stomp_anim - 1, 0)
	hurt_anim = maxi(hurt_anim - 1, 0)
	if not on_ground and not diving and dives > 0 and input["down"] and input["stomp"] and (edges["stomp_pressed"] or edges["down_pressed"]):
		diving = true
		dives -= 1
		out.append({"type": "dive_start"})
	if diving:
		vel = Vector2(0.0, B.DIVE_SPEED)
	else:
		var target := move * B.MOVE_SPEED
		if on_ground:
			vel.x = target
		else:
			vel.x = move_toward(vel.x, target, B.AIR_ACCEL * B.DT)
		if on_ground and edges["jump_pressed"]:
			vel.y = -B.JUMP_V
			on_ground = false
			out.append({"type": "jump"})
		elif not on_ground:
			vel.y = minf(vel.y + B.G * B.DT, B.MAX_FALL)
	fall_vy = vel.y
	var m := tiles.move(pos, vel, B.ROBOT_W, B.ROBOT_H, B.DT, diving)
	pos = m["pos"]
	vel = m["vel"]
	if not m["broken"].is_empty():  # 急降下で壊せる床を割った(D-3)
		out.append({"type": "break_floor", "cells": m["broken"]})
	var was_ground := on_ground
	on_ground = vel.y >= 0.0 and tiles.on_ground(pos, B.ROBOT_W)
	if on_ground:
		vel.y = 0.0
		if not was_ground:
			diving = false
			out.append({"type": "land"})
	return out


## 跳ね返る(踏んだ時)。high なら高く(FR-3)。
func bounce(high: bool) -> void:
	vel.y = -(B.BOUNCE_HIGH_V if high else B.BOUNCE_V)
	on_ground = false
	stomp_anim = B.STOMP_ANIM_TICKS


func add_dive(n: int) -> void:
	dives = clampi(dives + n, 0, B.DIVE_MAX)


## 被弾(FR-7)。from_x の敵から離れる向きへ弾く。
func hurt(from_x: float) -> void:
	hp = maxi(hp - 1, 0)
	invuln = B.INVULN_TICKS
	hurt_anim = B.HURT_ANIM_TICKS
	diving = false
	var away := 1.0 if pos.x >= from_x else -1.0
	vel = Vector2(away * B.HURT_KNOCK_X, -B.HURT_KNOCK_V)
	on_ground = false


func box() -> Rect2:
	return Rect2(pos.x - B.ROBOT_W / 2, pos.y - B.ROBOT_H, B.ROBOT_W, B.ROBOT_H)


func anim() -> String:
	if hurt_anim > 0:
		return "hurt"
	if diving:
		return "dive"
	if stomp_anim > 0:
		return "stomp"
	if on_ground:
		return "roll" if vel.x != 0.0 else "idle"
	return "jump" if vel.y < 0.0 else "fall"
