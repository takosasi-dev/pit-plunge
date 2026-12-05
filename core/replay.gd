# 入力の記録(data/replays/<名前>.json)を、step() 1 回ごとの入力の列に広げる。テスト・--smoke・道具が使う。
# 記録の形: {"version": 1, "seed": 42, "inputs": [[回数, "文字"], ...]}。文字は L 左・R 右・D 下・J 跳ぶ・S 踏むボタン。
# 回数は step() の回数(ヒットストップの間も 1 回)。書き出しに入れるので core/ と data/ に置く。写し元: knock-chain の core/replay.gd(コミット acc40f8)。
extends RefCounted

const DIR := "res://data/replays"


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
