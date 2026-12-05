# 入力の記録(data/replays/<名前>.json)を、step() 1 回ごとの入力の列に広げる。テスト・--smoke・道具が使う。
# 記録の形: {"version": 1, "seed": 42, "chunks": [区画の名前, ...](省くと区域の並べ方), "inputs": [[回数, "文字"], ...], "expect": {event: 最低の回数}}。文字は L 左・R 右・D 下・J 跳ぶ・S 踏むボタン。
# 回数は step() の回数(ヒットストップの間も 1 回)。書き出しに入れるので core/ と data/ に置く。写し元: knock-chain の core/replay.gd(コミット acc40f8)。
extends RefCounted

const DIR := "res://data/replays"
# --smoke が順に流す記録(区域 1 の固定の 3 区画・溜まり 0 で入る区画 3・Phase 2 の物を 1 つずつ見せる候補の区画・種で組む本番の道)
const SMOKE := ["area1", "p2_spike0", "p2_bats", "p2_shells", "p2_jelly", "p2_turret", "p2_break", "p2_spikes", "p2_seeded"]
const World := preload("res://core/world.gd")
const ChunkStore := preload("res://core/chunk_store.gd")


static func input_of(keys: String) -> Dictionary:
	var move := (1 if "R" in keys else 0) - (1 if "L" in keys else 0)
	return {"move": move, "down": "D" in keys, "jump": "J" in keys, "stomp": "S" in keys}


static func expand(segments: Array) -> Array:
	var out: Array = []
	for seg: Array in segments:
		var one := input_of(str(seg[1]))
		for i in int(seg[0]):
			out.append(one)
	return out


## "40:R,30:RJ,300:" の形(道具の引数)を記録の inputs の形にする。
static func parse(text: String) -> Array:
	var segs: Array = []
	for part: String in text.split(",", false):
		var kv := part.split(":")
		segs.append([kv[0].to_int(), kv[1] if kv.size() > 1 else ""])
	return segs


## 読めなければ空の辞書。
static func load_replay(replay_name: String) -> Dictionary:
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR.path_join(replay_name + ".json")))
	if typeof(doc) != TYPE_DICTIONARY or int(doc.get("version", 0)) != 1:
		return {}
	return doc


## 記録の種で潜りを作る。記録に "chunks"(区画の名前の列)があれば、区域の並べ方の代わりにその区画だけをその順に積む。
static func world_of(rec: Dictionary) -> World:
	var names: Array = rec.get("chunks", [])
	var order := ChunkStore.chunks_named(1, names) if not names.is_empty() else []
	return World.new(int(rec.get("seed", 0)), "normal", order)


## 記録の expect の数え方: event の type ごとの回数。shell の 1 回目(flip)は "flip" にも数え、"best_bank" は確定した最大の連鎖。
static func count(counts: Dictionary, e: Dictionary) -> void:
	counts[e["type"]] = int(counts.get(e["type"], 0)) + 1
	if e.get("flip", false):
		counts["flip"] = int(counts.get("flip", 0)) + 1
	if e["type"] == "combo_bank":
		counts["best_bank"] = maxi(int(counts.get("best_bank", 0)), int(e["count"]))


## 記録の expect に足りない物の理由(空なら記録どおり)。"end" は最後の状態(省くと rest = 区域を抜けて休み部屋)、ほかは最低の回数。
static func unmet(rec: Dictionary, counts: Dictionary, end_state: String) -> Array:
	var want: Dictionary = rec.get("expect", {})
	var out: Array = []
	if end_state != str(want.get("end", "rest")):
		out.append("終わりの状態 %s(%s のはず)" % [end_state, want.get("end", "rest")])
	for k: String in want:
		if k != "end" and int(counts.get(k, 0)) < int(want[k]):
			out.append("%s が %d 回(%d 回以上のはず)" % [k, int(counts.get(k, 0)), int(want[k])])
	return out


## 記録を最後まで(止まるまで)流す。{world, counts, state}。テストと道具が使う(--smoke は画面の中で同じ数え方をする)。
static func run(rec: Dictionary) -> Dictionary:
	var w := world_of(rec)
	var counts := {}
	for inp: Dictionary in expand(rec.get("inputs", [])):
		w.step(inp)
		for e: Dictionary in w.events():
			count(counts, e)
		if w.state() != "playing":
			break
	return {"world": w, "counts": counts, "state": w.state()}
