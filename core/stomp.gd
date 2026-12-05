# 踏む・急降下で倒す・被弾の判定(§9.6)。この判定はここにだけ書く(INV-2)。
# 1. 下向きに動いていて、足元の点が敵の当たりの上半分 → 踏む(踏める敵)。2. 急降下中は触れた敵を全部倒す。
# 3. それ以外で触れたら被弾(区画 1 の敵を除く。D-4)。4. 同じ tick に 2 体踏めば両方倒し、連鎖 +2、跳ねるのは 1 回。
extends RefCounted

const B := preload("res://core/balance.gd")
const Robot := preload("res://core/robot.gd")
const Combo := preload("res://core/combo.gd")
const Kinds := preload("res://core/enemy_kinds.gd")


static func _enemy(e: Kinds.Enemy) -> Dictionary:
	return {"id": e.id, "kind": e.kind, "pos": [e.pos.x, e.pos.y]}


## 判定して、倒す・跳ねる・連鎖・急降下の溜まり・被弾をその場で効かせる。{events, hitstop}。
## stomp_held: この tick に踏むボタンを押しているか(FR-3 の高く跳ねる)。
static func resolve(robot: Robot, enemies: Array, combo: Combo, stomp_held: bool) -> Dictionary:
	var events: Array = []
	var hitstop := 0
	var rb := robot.box()
	var falling := robot.fall_vy > 0.0
	var foot := robot.pos.y
	var stomped: Array = []
	var hurt_by: Kinds.Enemy = null
	for e: Kinds.Enemy in enemies:
		if not e.alive:
			continue
		var eb := e.box()
		if not rb.intersects(eb):
			continue
		if robot.diving:
			e.alive = false
			events.append({"type": "dive_kill", "enemy": _enemy(e)})
			hitstop = maxi(hitstop, B.HITSTOP_DIVE_KILL)
		elif Kinds.SOFT[e.kind] and falling and foot <= eb.position.y + eb.size.y / 2:
			stomped.append(e)
		elif hurt_by == null and not e.gentle:
			hurt_by = e
	if not stomped.is_empty():
		for e: Kinds.Enemy in stomped:
			e.alive = false
			robot.add_dive(1)  # 踏んで倒すたびに 1 溜まる(D-3)
			events.append({"type": "stomp", "enemy": _enemy(e), "combo": combo.add(1)})
		robot.bounce(stomp_held)
		hitstop = maxi(hitstop, mini(B.HITSTOP_STOMP + combo.count / B.HITSTOP_COMBO_STEP, B.HITSTOP_MAX))
		return {"events": events, "hitstop": hitstop}  # 踏んだ tick は被弾を見ない(跳ねた後の位置で見直す。§10)
	if hurt_by != null and robot.invuln == 0:
		robot.hurt(hurt_by.pos.x)
		events.append({"type": "hurt", "hp": robot.hp})
		var lost := combo.lose()
		if not lost.is_empty():
			events.append(lost)
	return {"events": events, "hitstop": hitstop}
