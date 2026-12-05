# 日付 → 今日の潜りの種(FR-13)。日付は ui が取って渡す(core は時計を読まない。INV-1)。
# 同じ日付なら、どの PC でも同じ種(整数の演算だけ)。変えると過去の日の穴が変わるので変えない(tests/test_save.gd が値を固定している)。
extends RefCounted


## 記録の鍵(§9.8 の {日付: ...})。
static func key_of(y: int, m: int, d: int) -> String:
	return "%04d-%02d-%02d" % [y, m, d]


## 種(1 以上、32 bit)。年月日の数を murmur3 の終わりの段で混ぜる(隣の日が似た種にならない)。
static func seed_of(y: int, m: int, d: int) -> int:
	var x := (y * 10000 + m * 100 + d) & 0xFFFFFFFF
	x ^= x >> 16
	x = (x * 0x85EBCA6B) & 0xFFFFFFFF
	x ^= x >> 13
	x = (x * 0xC2B2AE35) & 0xFFFFFFFF
	x ^= x >> 16
	return x if x != 0 else 1
