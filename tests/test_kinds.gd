# Phase 2 の敵 4 種(bat・shell・jelly・turret)・マス(足場・壊せる床・とげの床)・宝石を tick の単位で確かめる(§9.5〜§9.7・FR-6・FR-9)。
# 種類ごとに「この並びでこう動き、こう倒せる(倒せない)」。turret の予兆は TELEGRAPH_MIN より短くならない。
extends "res://tests/suite.gd"

const B := preload("res://core/balance.gd")
const World := preload("res://core/world.gd")
const Kinds := preload("res://core/enemy_kinds.gd")
const T := preload("res://tests/test_robot.gd")
const P := preload("res://tests/test_stomp.gd")
const Stomp := preload("res://core/stomp.gd")
const Combo := preload("res://core/combo.gd")

const IDLE := {"move": 0, "down": false, "jump": false, "stomp": false}


static func _rows(extra: Dictionary) -> Array:
	var rows: Array = []
	for r in B.CHUNK_ROWS:
		rows.append(extra.get(r, "##############" if r == B.CHUNK_ROWS - 1 else "#............#"))
	return rows


## n tick 進めて events を全部返す。
static func run(w: World, n: int, keys: String = "") -> Array:
	var all: Array = []
	for i in n:
		w.step(T.inp(keys))
		all.append_array(w.events())
	return all


static func of(ev: Array, t: String) -> Array:
	return ev.filter(func(e: Dictionary) -> bool: return e["type"] == t)


## ロボを床の上 x に立たせる。
static func stand(w: World, x: float) -> void:
	w.robot.pos = Vector2(x, 680)
	w.robot.vel = Vector2.ZERO
	w.robot.on_ground = true
	w.events()


## 空中で急降下を出す(溜まり 1 を足す)。
static func dive_from(w: World, x: float, y: float) -> void:
	w.robot.pos = Vector2(x, y)
	w.robot.vel = Vector2.ZERO
	w.robot.on_ground = false
	w.robot.dives = 1
	w.step(T.inp("D"))
	w.step(T.inp("DS"))


func test_platform_land_from_above_pass_from_below() -> bool:
	var w := T.world_with([], _rows({10: "#....----....#"}))
	w.robot.pos = Vector2(260, 100)
	w.robot.on_ground = false
	var ev := run(w, 120)
	ok(w.robot.on_ground, "上から落ちて足場に立つ(FR-9)")
	eq(w.robot.pos.y, 400.0, "足場の上の面")
	eq(of(ev, "land").size(), 1, "着地は 1 回(立っている間に着地を繰り返さない)")
	# 跳びの頂点が足場のマスの途中(床 680 から 144 px 上 = 536、13 行目のマスは 520〜560)でも、そこで止まらない
	var w2 := T.world_with([], _rows({13: "#....----....#"}))
	stand(w2, 260)
	var ev2 := run(w2, 1, "J")
	ev2.append_array(run(w2, 200))
	eq(w2.robot.pos.y, 680.0, "下から抜けて、床へ戻る")
	eq(of(ev2, "land").size(), 1, "途中で着地しない")
	# 頂点が足場の上なら、抜けた後に上の面に立つ
	var w3 := T.world_with([], _rows({15: "#....----....#"}))
	stand(w3, 260)
	run(w3, 1, "J")
	run(w3, 200)
	eq(w3.robot.pos.y, 600.0, "下から抜けて足場の上に立つ")
	return true


func test_breakable_floor_needs_dive_and_restores() -> bool:
	var w := T.world_with([], _rows({10: "#xxxxxxxxxxxx#"}))
	w.robot.pos = Vector2(260, 100)
	w.robot.on_ground = false
	run(w, 120)
	eq(w.robot.pos.y, 400.0, "急降下でなければ壊せる床に立つ")
	var w2 := T.world_with([], _rows({10: "#xxxxxxxxxxxx#"}))
	dive_from(w2, 260, 100)
	ok(w2.robot.diving, "急降下")
	var ev := run(w2, 120, "DS")
	var br := of(ev, "break_floor")
	eq(br.size(), 1, "break_floor が 1 回")
	if br.size() == 1:
		eq(br[0]["cells"], [[6, 10]], "ロボの幅のマスだけ割れる")
	eq(w2.robot.pos.y, 680.0, "割って下の床まで落ちる")
	eq(w2.tiles.cell(6, 10), ".", "割れたマスは空")
	eq(w2.snapshot()["tiles_changed"], [[6, 10]], "snapshot の tiles_changed")
	w2.restart_area()
	eq(w2.tiles.cell(6, 10), "x", "区域の頭からやり直すと床が戻る")
	eq(w2.snapshot()["tiles_changed"], [], "割れたマスの記録も空")
	return true


func test_spike_floor_hurts_even_diving_and_loses_combo() -> bool:
	var spikes := _rows({17: "##****########"})
	var w := T.world_with([], spikes)
	w.robot.pos = Vector2(140, 600)
	w.robot.on_ground = false
	w.combo.count = 2
	var ev := run(w, 60)
	eq(of(ev, "hurt").size(), 1, "とげの床に着くと被弾(FR-7)")
	eq(w.robot.hp, B.PLAYER_HP - 1, "体力 -1")
	eq(of(ev, "combo_bank").size(), 0, "とげの床への着地は確定しない")
	eq(of(ev, "combo_lost").size(), 1, "連鎖は確定せずに終わる")
	var w2 := T.world_with([], spikes)
	dive_from(w2, 140, 500)
	var ev2 := run(w2, 60, "DS")
	eq(of(ev2, "hurt").size(), 1, "急降下中でも痛い(§10)")
	ok(not w2.robot.diving, "被弾で急降下が終わる")
	return true


func test_bat_wobbles_stomp_kills_side_hurts() -> bool:
	var w := T.world_with([["bat", 6, 8]])
	var e: Kinds.Enemy = w.enemies[0]
	var home := e.pos
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	w.robot.pos = Vector2(40, 680)  # 離れた床の上
	w.robot.on_ground = true
	for i in 600:
		w.step(IDLE)
		lo = lo.min(e.pos - home)
		hi = hi.max(e.pos - home)
	var f: Array = B.FLOAT["bat"]
	ok(hi.x - lo.x > float(f[0]) and hi.x <= float(f[0]) + 0.01 and lo.x >= -float(f[0]) - 0.01, "横に振れ幅の中で揺れる(%.1f〜%.1f)" % [lo.x, hi.x])
	ok(hi.y <= float(f[1]) + 0.01 and lo.y >= -float(f[1]) - 0.01 and hi.y - lo.y > 1.0, "縦にも少し揺れる")
	eq(P.types(P.drop(w, e.pos.x, e.box().position.y - 2, 300)), ["stomp"], "上から踏むと倒れる(§9.7)")
	eq(w.robot.dives, 1, "急降下が溜まる")
	var w2 := T.world_with([["bat", 6, 8]])
	var e2: Kinds.Enemy = w2.enemies[0]
	w2.robot.pos = Vector2(e2.pos.x - 24, e2.pos.y + 6)  # 横から(足元が敵の下半分)
	w2.robot.on_ground = false
	w2.events()
	w2.step(IDLE)
	eq(P.types(w2.events()), ["hurt"], "横から触れると痛い")
	return true


func test_shell_flips_then_dies() -> bool:
	var w := T.world_with([["shell", 6, 16]])
	var e: Kinds.Enemy = w.enemies[0]
	var x0 := e.pos.x
	w.robot.pos = Vector2(40, 100)
	run(w, 120)
	ok(e.pos.x != x0, "歩く")
	var ev := P.drop(w, e.pos.x, 600, 300)
	eq(P.types(ev), ["stomp"], "1 回目も stomp")
	ok(ev[0].get("flip", false), "ひっくり返るだけ(flip)")
	eq(int(ev[0]["combo"]), 1, "連鎖に数える(§9.7)")
	ok(e.alive and e.flipped, "倒れていない")
	eq(w.robot.dives, 0, "倒していないので溜まらない")
	eq(w.gems.size(), 0, "宝石は落とさない")
	var x1 := e.pos.x
	var all := run(w, 200)
	eq(of(all, "hurt").size(), 0, "跳ね上がる時に、まだ重なっていても痛くない")
	var st := of(all, "stomp")
	eq(st.size(), 1, "跳ねて落ちてきて 2 回目を踏む")
	ok(not e.alive, "2 回目で倒れる")
	eq(e.pos.x, x1, "ひっくり返った後は歩かない")
	if st.size() == 1:
		eq(int(st[0]["combo"]), 2, "連鎖 2")
	eq(w.robot.dives, 1, "倒すと溜まる")
	return true


func test_jelly_bounces_high_not_counted_never_dies() -> bool:
	var w := T.world_with([["jelly", 6, 10]])
	var e: Kinds.Enemy = w.enemies[0]
	w.combo.count = 2
	var ev := P.drop(w, e.pos.x, e.box().position.y - 2, 300)
	eq(P.types(ev), ["bounce"], "踏むと bounce")
	eq(w.robot.vel.y, -B.BOUNCE_HIGH_V, "ボタンを押していなくても高く跳ねる(§9.7)")
	eq(w.combo.count, 2, "連鎖に数えない(途切れもしない)")
	eq(w.robot.dives, 0, "溜まらない")
	ok(e.alive, "倒れない")
	var after := run(w, 30)
	eq(of(after, "hurt").size(), 0, "跳ね上がる時に痛くない")
	var w2 := T.world_with([["jelly", 6, 10]])
	dive_from(w2, w2.enemies[0].pos.x, 200)
	var ev2 := run(w2, 120, "DS")
	eq(of(ev2, "dive_kill").size(), 0, "急降下でも倒れない")
	eq(of(ev2, "hurt").size(), 0, "急降下は痛くなく素通りする")
	ok(w2.enemies[0].alive, "生きている")
	eq(w2.robot.pos.y, 680.0, "床まで落ちた")
	return true


func test_turret_telegraph_shoot_and_dive_kill() -> bool:
	var w := T.world_with([["turret", 1, 16]])
	var e: Kinds.Enemy = w.enemies[0]
	eq(e.dir, 1, "左の壁に付いて右を向く")
	stand(w, 460)
	ok(B.TURRET_TELEGRAPH >= B.TELEGRAPH_MIN, "予兆の長さは最短以上")
	var warn_run := 0
	var shots: Array = []  # 撃った tick の直前に続いた予兆の長さ
	var hurt_at := -1
	for i in B.TURRET_PERIOD * 3:
		w.step(IDLE)
		var ev := w.events()
		var warn: bool = w.snapshot()["enemies_near"][0]["warn"]
		if not of(ev, "shot").is_empty():
			shots.append(warn_run)
		warn_run = warn_run + 1 if warn else 0
		if hurt_at < 0 and not of(ev, "hurt").is_empty():
			hurt_at = i
	ok(shots.size() >= 2, "繰り返し撃つ(%d 回)" % shots.size())
	eq(shots[0] if not shots.is_empty() else -1, B.TURRET_TELEGRAPH, "起きてから最初の弾の前にも、予兆が全部ある")
	ok(shots.all(func(n: int) -> bool: return n >= B.TELEGRAPH_MIN), "どの弾も予兆 %d tick 以上の後(%s)" % [B.TELEGRAPH_MIN, shots])
	ok(hurt_at > B.TURRET_PERIOD, "弾が横へ飛んで、並びに立つロボに当たる")
	eq(w.robot.hp, B.PLAYER_HP - 1, "体力 -1(無敵の間の弾は消えるだけ)")
	# 遠いと寝ている
	var e2 := Kinds.Enemy.new()
	e2.kind = "turret"
	e2.pos = Vector2(60, 680)
	for i in B.TURRET_PERIOD * 2:
		ok(Kinds.step(e2, w.tiles, 680.0 - B.TURRET_WAKE_PX - 10.0) == null, "ロボが遠いと撃たない")
	eq(e2.timer, 0, "寝ている間は数えない")
	# 弾は壁で消える
	var w3 := T.world_with([["turret", 1, 16]])
	stand(w3, 460)
	w3.robot.pos.y = 300  # 弾の高さに居ない(起きる距離の中)
	w3.robot.on_ground = false
	var far := 0.0
	var vanished := false
	for i in B.TURRET_PERIOD * 3 - 1:  # 3 発目の前まで
		w3.robot.pos = Vector2(460, 300)
		w3.robot.vel = Vector2.ZERO
		var before := w3.shots.size()
		w3.step(IDLE)
		vanished = vanished or w3.shots.size() < before
		for s: Kinds.Shot in w3.shots:
			far = maxf(far, s.pos.x)
	ok(far > 500.0, "右の壁の近くまで飛んだ(%.0f)" % far)
	ok(vanished, "右の壁に当たって消えた")
	ok(w3.shots.size() <= 1, "消えずに残る弾は無い")
	# 上から踏むと痛く、急降下なら倒せる
	var w4 := T.world_with([["turret", 1, 16]])
	eq(P.types(P.drop(w4, 60, 600, 300)), ["hurt"], "踏めない(§9.7)")
	var w5 := T.world_with([["turret", 1, 16]])
	dive_from(w5, 60, 400)
	var ev5 := run(w5, 60, "DS")
	eq(of(ev5, "dive_kill").size(), 1, "急降下で倒せる")
	return true


func test_gems_drop_pick_and_multiply() -> bool:
	# 踏んで倒す → 真ん中に宝石 → 跳ねて落ちてくる途中に拾う(保留) → 着地で 保留 × 連鎖
	var w := T.world_with([["blob", 6, 16]])
	P.drop(w, 260, 600, 300)
	eq(w.gems.size(), 1, "倒した敵が宝石を落とす(FR-6)")
	var g: Dictionary = w.gems[0]
	eq(g["pos"], w.enemies[0].pos - Vector2(0, 14), "倒した敵の真ん中")
	eq(int(g["value"]), int(B.GEM_VALUE["blob"]), "値")
	var ev := run(w, B.GEM_PICK_DELAY - 2)
	eq(of(ev, "gem").size(), 0, "出てすぐは拾えない")
	ev = run(w, 200)
	var picked := of(ev, "gem")
	eq(picked.size(), 1, "落ちてくる途中に拾う")
	if picked.size() == 1:
		ok(picked[0]["pending"], "連鎖の途中なので保留")
	var bank := of(ev, "combo_bank")
	eq(bank.size(), 1, "着地で確定")
	if bank.size() == 1:
		eq(int(bank[0]["gems"]), 1 * 1, "保留 1 × 連鎖 1")
	eq(w.gems_total, 1, "合計")
	# 連鎖が無い時に拾った宝石はそのまま入る(急降下で倒した urchin の宝石を、床に立って拾う)
	var w2 := T.world_with([["urchin", 6, 16]])
	dive_from(w2, 260, 400)
	var ev2 := run(w2, 200)
	eq(of(ev2, "dive_kill").size(), 1, "急降下で倒す")
	var p2 := of(ev2, "gem")
	eq(p2.size(), 1, "床で拾う")
	if p2.size() == 1:
		ok(not p2[0]["pending"], "連鎖が無いので保留でない")
	eq(w2.gems_total, int(B.GEM_VALUE["urchin"]), "そのまま合計に入る")
	return true


## Phase 2 の担当の質問への決定(phase3 の指示): どれも今のまま。変えたら落ちるように固定する。
func test_decided_shot_hurts_while_diving() -> bool:
	# 急降下中の弾は痛いまま(とげの床と同じ。急降下は弾を消さない)
	var w := T.world_with([])
	w.robot.pos = Vector2(260, 300)
	w.robot.on_ground = false
	w.robot.diving = true
	var s := Kinds.Shot.new()
	s.pos = w.robot.pos - Vector2(0, B.ROBOT_H / 2)
	var res := Stomp.resolve(w.robot, [], w.combo, false, [s], w.tiles)
	eq(P.types(res["events"]), ["hurt"], "急降下中でも弾は痛い")
	ok(not s.alive, "当たった弾は消える")
	return true


func test_decided_gem_multiplier_is_combo_count() -> bool:
	# 宝石の倍率は連鎖数のまま: 連鎖 3 の途中で 2 拾って着地 → 6
	var c := Combo.new()
	c.add(3)
	ok(c.add_gem(2), "連鎖の途中は保留")
	eq(c.bank()["gems"], 6, "保留 2 × 連鎖 3")
	return true


func test_decided_spike_chunk_keeps_bat() -> bool:
	# 区画 3 のとげの蓋の上の bat はそのまま(急降下 0 で入っても区画の中で溜められる)
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/chunks/1/a1_spike.json"))
	ok(doc["enemies"].any(func(e: Dictionary) -> bool: return e["kind"] == "bat"), "a1_spike に bat がある")
	return true
