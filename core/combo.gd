# 連鎖(D-2): 空中で踏んだ数。着地で宝石 × 倍率で確定(combo_bank)、被弾で確定せずに終わる(combo_lost)。
# 宝石は Phase 2。Phase 1 では gems_pending はいつも 0 で、確定の gems も 0(倍率の式は宝石と一緒に Phase 2 で決める)。
extends RefCounted

var count := 0
var gems_pending := 0


func add(n: int) -> int:
	count += n
	return count


## 着地。連鎖があれば確定の event を返す(無ければ空)。
func bank() -> Dictionary:
	if count == 0:
		return {}
	var e := {"type": "combo_bank", "count": count, "gems": gems_pending}
	count = 0
	gems_pending = 0
	return e


## 被弾。連鎖があれば失う event を返す(宝石の確定は無い。AC-7)。
func lose() -> Dictionary:
	if count == 0:
		return {}
	var e := {"type": "combo_lost", "count": count}
	count = 0
	gems_pending = 0
	return e
