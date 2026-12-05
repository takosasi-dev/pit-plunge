# 踏む・急降下・被弾(§9.6・D-1〜D-4・FR-3・FR-7)を tick の単位で確かめる。AC-5・AC-7・AC-8・INV-5・ヒットストップ。
# 敵の上にロボを置いて落とす(置くのはテストの準備。判定は stomp.gd がする)。
extends "res://tests/suite.gd"

const B := preload("res://core/balance.gd")
const World := preload("res://core/world.gd")
const Rng := preload("res://core/rng.gd")
const T := preload("res://tests/test_robot.gd")

const IDLE := {"move": 0, "down": false, "jump": false, "stomp": false}


## ロボを (x, y) に置き、下向き vy で落とす。何かの events が出るまで進め、その tick の events を返す。
static func drop(w: World, x: float, y: float, vy: float, keys: String = "") -> Array:
	w.robot.pos = Vector2(x, y)
	w.robot.vel = Vector2(0, vy)
	w.robot.on_ground = false
	w.events()
	for i in 240:
		w.step(T.inp(keys))
		var ev := w.events().filter(func(e: Dictionary) -> bool: return e["type"] != "land")
		if not ev.is_empty():
			return ev
	return []


static func types(ev: Array) -> Array:
	return ev.map(func(e: Dictionary) -> String: return e["type"])


func test_ac5_stomp_from_above_hurt_from_side() -> bool:
	var w := T.world_with([["blob", 6, 16]])
	var ev := drop(w, 260, 600, 300)
	eq(types(ev), ["stomp"], "上から速さ 300 で落ちて触れると stomp(AC-5)")
	eq(int(ev[0]["combo"]), 1, "連鎖 1")
	eq(w.robot.vel.y, -B.BOUNCE_V, "BOUNCE_V で跳ねる(FR-3)")
	eq(w.robot.dives, 1, "踏んで倒すと急降下が 1 溜まる(D-3)")
	ok(not w.enemies[0].alive, "倒れた")
	# 横から: 床の上で右へ転がって触れる
	var w2 := T.world_with([["blob", 8, 16]])
	w2.robot.pos = Vector2(200, 680)  # 床の上に置く(頭から落とすと blob を踏んでしまう)
	w2.robot.on_ground = true
	w2.events()
	var hurt: Array = []
	for i in 120:
		w2.step(T.inp("R"))
		hurt = w2.events().filter(func(e: Dictionary) -> bool: return e["type"] == "hurt")
		if not hurt.is_empty():
			break
	eq(hurt.size(), 1, "横から触れると hurt(AC-5、区画 1 の外)")
	eq(w2.robot.hp, B.PLAYER_HP - 1, "体力 -1(FR-7)")
	eq(w2.robot.invuln, B.INVULN_TICKS, "無敵")
	ok(w2.enemies[0].alive, "横から触れても倒れない")
	return true


func test_stomp_needs_upper_half_and_falling() -> bool:
	var w := T.world_with([["blob", 6, 16]])
	# 下から上へ動いている時に触れたら被弾
	w.robot.pos = Vector2(260, 676)
	w.robot.vel = Vector2(0, -400)
	w.robot.on_ground = false
	w.events()
	w.step(IDLE)
	eq(types(w.events()), ["hurt"], "上へ動いている時は踏めない(D-1)")
	return true


func test_high_bounce_when_stomp_held() -> bool:
	var w := T.world_with([["blob", 6, 16]])
	drop(w, 260, 600, 300, "S")
	eq(w.robot.vel.y, -B.BOUNCE_HIGH_V, "踏む瞬間に踏むボタンを押していれば高く跳ねる(FR-3)")
	return true


func test_two_at_once_one_bounce() -> bool:
	var w := T.world_with([["blob", 6, 16], ["blob", 7, 16]])
	var ev := drop(w, 280, 600, 300)
	eq(types(ev), ["stomp", "stomp"], "同じ tick に 2 体踏む(§9.6 の 4)")
	eq(w.combo.count, 2, "連鎖 +2")
	eq(w.robot.dives, 2, "溜まりも 2")
	eq(w.robot.vel.y, -B.BOUNCE_V, "跳ねるのは 1 回")
	ok(not w.enemies[0].alive and not w.enemies[1].alive, "両方倒れた")
	return true


func test_urchin_hurts_from_above_dive_kills() -> bool:
	var w := T.world_with([["urchin", 6, 16]])
	eq(types(drop(w, 260, 600, 300)), ["hurt"], "とげの敵は踏めない(§9.7)")
	ok(w.enemies[0].alive, "倒れない")
	var w2 := T.world_with([["urchin", 6, 16], ["blob", 2, 16]])
	w2.robot.dives = 1
	w2.robot.pos = Vector2(260, 500)
	w2.robot.on_ground = false
	w2.step(IDLE)
	w2.step(T.inp("DS"))
	var ev: Array = []
	for i in 60:
		w2.step(T.inp("DS"))
		ev.append_array(w2.events())
	ok(types(ev).has("dive_kill"), "急降下なら倒せる(D-3)")
	ok(not types(ev).has("hurt"), "急降下中は痛くない")
	ok(not w2.enemies[0].alive, "倒れた")
	eq(w2.robot.dives, 0, "急降下で倒しても溜まらない")
	eq(w2.combo.count, 0, "急降下で倒しても連鎖に数えない")
	return true


func test_gentle_chunk_side_touch_safe_and_still() -> bool:
	var c := T.chunk([["blob", 8, 16]], [], 1, 0)  # 区域 1 の fixed_index 0 = 区画 1
	var w := World.new(1, "normal", [c])
	ok(w.enemies[0].gentle, "区画 1 の敵")
	var x0: float = w.enemies[0].pos.x
	w.robot.pos = Vector2(200, 680)
	w.robot.on_ground = true
	w.events()
	var all: Array = []
	for i in 200:
		w.step(T.inp("R"))
		all.append_array(w.events())
	ok(not types(all).has("hurt"), "区画 1 は横から触れても痛くない(D-4)")
	eq(w.enemies[0].pos.x, x0, "区画 1 の敵は動かない")
	eq(types(drop(w, 340, 600, 300)), ["stomp"], "区画 1 でも上からは踏める")
	return true


func test_blob_walks_and_turns_on_ledge() -> bool:
	var rows: Array = []
	for r in B.CHUNK_ROWS:
		rows.append("#....##......#" if r == 9 else ("##############" if r == B.CHUNK_ROWS - 1 else "#............#"))
	var w := T.world_with([["blob", 5, 8]], rows)
	var lo := INF
	var hi := -INF
	for i in 1200:
		w.step(IDLE)
		var e = w.enemies[0]
		lo = minf(lo, e.pos.x)
		hi = maxf(hi, e.pos.x)
		if e.pos.y != 360.0:
			errors.append("落ちた")
			break
	ok(lo >= 200.0 + 18.0 - 0.01 and hi <= 280.0 - 18.0 + 0.01, "足場の上だけを歩く(%.1f〜%.1f)" % [lo, hi])
	ok(hi - lo > 30.0, "歩いて引き返した")
	return true


func test_hitstop_ticks() -> bool:
	var w := T.world_with([["blob", 6, 16]])
	drop(w, 260, 600, 300)
	eq(w.hitstop_left, B.HITSTOP_STOMP, "踏むと 3 tick 止まる")
	var y := w.robot.pos.y
	w.step(IDLE)
	eq(w.robot.pos.y, y, "止めの間は進まない")
	var w5 := T.world_with([["blob", 6, 16]])
	w5.combo.count = 4
	drop(w5, 260, 600, 300)
	eq(w5.hitstop_left, B.HITSTOP_STOMP + 1, "連鎖 5 で +1")
	var w40 := T.world_with([["blob", 6, 16]])
	w40.combo.count = 40
	drop(w40, 260, 600, 300)
	eq(w40.hitstop_left, B.HITSTOP_MAX, "上限 8")
	return true


func test_press_during_hitstop_is_kept() -> bool:
	var w := T.world_with([["blob", 6, 16]])
	drop(w, 260, 600, 300)
	w.step(T.inp("D"))
	w.step(T.inp("DS"))  # 止めの間に押した瞬間
	while w.hitstop_left > 0:
		w.step(T.inp("DS"))
	w.step(T.inp("DS"))
	ok(w.robot.diving, "止めの間に押した急降下は、明けた tick に効く")
	return true


func test_ac7_hurt_mid_combo_loses_without_bank() -> bool:
	var enemies: Array = []
	for c in range(1, 6):
		enemies.append(["blob", c * 2, 16])
	enemies.append(["urchin", 11, 10])
	var w := T.world_with(enemies)
	var all: Array = []
	for i in 5:
		var x: float = w.enemies[i].pos.x
		all.append_array(drop(w, x, 600, 300))
	eq(w.combo.count, 5, "連鎖 5")
	ok(w.combo.add_gem(3), "連鎖の途中で拾った宝石は保留になる")
	var total := w.gems_total
	w.gems.clear()  # 落ちる先に残った宝石を拾わせない(合計が増えないことだけを見る)
	all.append_array(drop(w, 460, 360, 300))
	var lost := all.filter(func(e: Dictionary) -> bool: return e["type"] == "combo_lost")
	eq(lost.size(), 1, "combo_lost が 1 回")
	if lost.size() == 1:
		eq(int(lost[0]["count"]), 5, "combo_lost {count: 5}(AC-7)")
	for i in 200:  # 着地しても確定は無い
		w.step(IDLE)
		all.append_array(w.events())
	eq(all.filter(func(e: Dictionary) -> bool: return e["type"] == "combo_bank").size(), 0, "宝石の確定が無い(AC-7)")
	eq(w.gems_total, total, "保留の宝石は合計に入らない(AC-7)")
	eq(w.combo.count, 0, "連鎖は終わった")
	return true


func test_bank_on_landing() -> bool:
	var w := T.world_with([["blob", 6, 16], ["blob", 9, 16]])
	drop(w, 260, 600, 300)
	drop(w, 380, 600, 300)
	var all: Array = []
	for i in 300:
		w.step(IDLE)
		all.append_array(w.events())
	var bank := all.filter(func(e: Dictionary) -> bool: return e["type"] == "combo_bank")
	eq(bank.size(), 1, "着地で確定(D-2)")
	if bank.size() == 1:
		eq(int(bank[0]["count"]), 2, "確定した連鎖")
		var picked := all.filter(func(e: Dictionary) -> bool: return e["type"] == "gem" and e["pending"])
		ok(picked.size() >= 1, "跳ね返りで落ちてくる途中に、倒した blob の宝石を拾った")
		eq(int(bank[0]["gems"]), picked.size() * 2, "確定の宝石 = 保留 × 連鎖 2(FR-6)")
		eq(w.gems_total, int(bank[0]["gems"]), "確定した宝石が合計に入る")
	return true


func test_ac8_dives_stay_0_to_3_fuzz() -> bool:
	# 床に blob・shell・とげの敵、宙にとげの敵・bat・jelly、壁に turret。でたらめな入力で 1 万 tick。400 tick ごとに敵を起こし、体力が減ったら戻す
	var enemies: Array = []
	for c in range(1, 13):
		enemies.append(["urchin" if c % 3 == 0 else ("shell" if c % 4 == 1 else "blob"), c, 16])
	for c in [3, 7, 10]:
		enemies.append(["urchin", c, 9])
	enemies.append_array([["bat", 5, 12], ["jelly", 9, 12], ["turret", 1, 14], ["turret", 12, 11]])
	var w := T.world_with(enemies)
	var rng := Rng.new(2024)
	var keys := ["", "L", "R", "J", "S", "D", "DS", "LJ", "RJ", "LS", "RS", "LDS", "RDS"]
	var seen := {"stomp": 0, "dive_start": 0, "dive_kill": 0, "hurt": 0, "shot": 0}
	var bad := 0
	for i in 10000:
		w.step(T.inp(keys[rng.range_int(keys.size())]))
		for e: Dictionary in w.events():
			if seen.has(e["type"]):
				seen[e["type"]] += 1
		if w.robot.dives < 0 or w.robot.dives > B.DIVE_MAX:
			bad += 1
		if w.robot.hp <= 1 or w.state() != "playing":
			w.robot.hp = B.PLAYER_HP
		if i % 400 == 0:
			for e in w.enemies:
				e.alive = true
				e.flipped = false
	eq(bad, 0, "急降下の数が 0〜3 を外れた tick の数(AC-8・INV-5)")
	for k: String in seen:
		ok(seen[k] > 0, "でたらめの中で %s が起きた(%d 回)" % [k, seen[k]])
	return true
