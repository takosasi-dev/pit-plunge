# 踏む・急降下で倒す・被弾の判定(§9.6)。この判定はここにだけ書く(INV-2。とげの床と turret の弾の被弾もここ)。
# 1. 下向きに動いていて、足元の点が敵の当たりの上半分 → 踏む(踏める敵)。2. 急降下中は触れた敵を全部倒す(jelly は倒れず素通り)。
# 3. それ以外で触れたら被弾(区画 1 の敵を除く。D-4)。4. 同じ tick に 2 体踏めば両方倒し、連鎖 +2、跳ねるのは 1 回。shell は 1 回目でひっくり返る。
extends RefCounted

const B := preload("res://core/balance.gd")
const Robot := preload("res://core/robot.gd")
const Combo := preload("res://core/combo.gd")
const Kinds := preload("res://core/enemy_kinds.gd")
const Tiles := preload("res://core/tiles.gd")


static func _enemy(e: Kinds.Enemy) -> Dictionary:
	return {"id": e.id, "kind": e.kind, "pos": [e.pos.x, e.pos.y]}


## とげの床に立っていて、痛い(無敵でない)か。world は、この時の着地を連鎖の確定に数えない(被弾で失うので)。
static func spiked(robot: Robot, tiles: Tiles) -> bool:
	return robot.invuln == 0 and tiles.on_spike(robot.pos, B.ROBOT_W)


## 判定して、倒す・跳ねる・連鎖・急降下の溜まり・被弾をその場で効かせる。{events, hitstop}。
## stomp_held: この tick に踏むボタンを押しているか(FR-3 の高く跳ねる)。shots は turret の弾(触れたら消える)。
static func resolve(robot: Robot, enemies: Array, combo: Combo, stomp_held: bool, shots: Array = [], tiles: Tiles = null) -> Dictionary:
	var events: Array = []
	var hitstop := 0
	var rb := robot.box()
	var falling := robot.fall_vy > 0.0
	var foot := robot.pos.y
	var stomped: Array = []
	var hurt := false
	var hurt_x := 0.0  # 弾く向きを決める、痛かった物の x
	for e: Kinds.Enemy in enemies:
		if not e.alive:
			continue
		var eb := e.box()
		if not rb.intersects(eb):
			robot.bounced_off.erase(e.id)
			continue
		if e.id in robot.bounced_off:  # 踏んで跳ねた直後で、まだ離れていない生きた敵(shell・jelly)は痛くない
			continue
		if robot.diving:
			if e.kind == "jelly":  # 倒れない(§9.7)。急降下は止まらず素通りする
				continue
			e.alive = false
			events.append({"type": "dive_kill", "enemy": _enemy(e)})
			hitstop = maxi(hitstop, B.HITSTOP_DIVE_KILL)
		elif Kinds.SOFT[e.kind] and falling and foot <= eb.position.y + eb.size.y / 2:
			stomped.append(e)
		elif not hurt and not e.gentle:
			hurt = true
			hurt_x = e.pos.x
	if not stomped.is_empty():
		var high := stomp_held
		var counted := false
		for e: Kinds.Enemy in stomped:
			if e.kind == "jelly":  # 倒れない・高く跳ねる・連鎖に数えない(§9.7)
				high = true
				robot.bounced_off.append(e.id)
				events.append({"type": "bounce", "enemy": _enemy(e)})
				hitstop = maxi(hitstop, B.HITSTOP_JELLY)
				continue
			counted = true
			if e.kind == "shell" and not e.flipped:  # 1 回目はひっくり返るだけ(連鎖に数える。倒していないので溜まらない)
				e.flipped = true
				robot.bounced_off.append(e.id)
				events.append({"type": "stomp", "enemy": _enemy(e), "combo": combo.add(1), "flip": true})
				continue
			e.alive = false
			robot.add_dive(1)  # 踏んで倒すたびに 1 溜まる(D-3)
			events.append({"type": "stomp", "enemy": _enemy(e), "combo": combo.add(1)})
		robot.bounce(high)
		if counted:
			hitstop = maxi(hitstop, mini(B.HITSTOP_STOMP + combo.count / B.HITSTOP_COMBO_STEP, B.HITSTOP_MAX))
		return {"events": events, "hitstop": hitstop}  # 踏んだ tick は被弾を見ない(跳ねた後の位置で見直す。§10)
	for s: Kinds.Shot in shots:
		if s.alive and rb.intersects(s.box()):
			s.alive = false
			if not hurt:
				hurt = true
				hurt_x = s.pos.x
	if not hurt and tiles != null and spiked(robot, tiles):  # とげの床は急降下中でも痛い(§10)
		hurt = true
		hurt_x = robot.pos.x
	if hurt and robot.invuln == 0:
		robot.hurt(hurt_x)
		events.append({"type": "hurt", "hp": robot.hp})
		var lost := combo.lose()
		if not lost.is_empty():
			events.append(lost)
	return {"events": events, "hitstop": hitstop}
