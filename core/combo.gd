# 連鎖(D-2): 空中で踏んだ数。着地で 保留の宝石 × 倍率(= 連鎖数)で確定(combo_bank)、被弾で確定せずに終わる(combo_lost)。
# 宝石(FR-6): 連鎖の途中で拾った物は保留にし、確定の時に倍率がかかる。連鎖が無い時に拾った物は、その場で入る(world が足す)。
extends RefCounted

var count := 0
var gems_pending := 0


func add(n: int) -> int:
	count += n
	return count


## 宝石を拾った。連鎖の途中なら保留にして真、連鎖が無ければ偽(そのまま入れる)。
func add_gem(value: int) -> bool:
	if count == 0:
		return false
	gems_pending += value
	return true


## 着地。連鎖があれば確定の event を返す(無ければ空)。gems は保留 × 連鎖数。
func bank() -> Dictionary:
	if count == 0:
		return {}
	var e := {"type": "combo_bank", "count": count, "gems": gems_pending * count}
	count = 0
	gems_pending = 0
	return e


## 被弾。連鎖があれば失う event を返す(宝石の確定は無い。AC-7)。
func lose() -> Dictionary:
	if count == 0:
		return {}
	var e := {"type": "combo_lost", "count": count, "gems": gems_pending}
	count = 0
	gems_pending = 0
	return e
