# 記録と設定の保存(§9.8・共通 §3): user://save.json。先頭に version。読めない・形が違う時は save.broken.json に退避して新しく始める。
# いつもの潜りの最速・最大連鎖、今日の潜りの {日付: {ticks, gems, combo}}(直近 60 日)、設定(音量・揺れ・白い光)、キーの割り当て。
# 書く時は .tmp に書いてから置き換える。場所は引数で変えられる(テストと --smoke は本物を触らない)。写し元: knock-chain の save/save_store.gd(コミット 7d72e4d)。
extends RefCounted

const B := preload("res://core/balance.gd")
const VERSION := 1
const SHAKES := ["0", "half", "full"]
const ACTIONS := ["move_left", "move_right", "down", "jump", "stomp", "restart", "pause"]  # 割り当てを変えられる動作(§9.1)

var path: String
var data: Dictionary = {}
var broken := false  # 読めなかったので退避して新しく始めた(タイトルに 1 行出す)


func _init(save_path: String = "user://save.json") -> void:
	path = save_path


## 時間(ticks)は 0 なら記録なし。normal.areas は最速を出した潜りの区域の数(区域が増えたら最速を取り直す)。
static func fresh() -> Dictionary:
	return {"version": VERSION, "normal": {"best_ticks": 0, "best_combo": 0, "areas": 0}, "daily": {},
		"settings": {"sfx": B.DEFAULT_SFX, "shake": "full", "flash": true}, "keymap": {}}


func broken_path() -> String:
	return path.get_base_dir().path_join("save.broken.json")


## 読む。無ければ新しく、読めなければ退避して新しく始めて書く。
func load_or_new() -> void:
	broken = false
	if not FileAccess.file_exists(path):
		data = fresh()
		return
	var json := JSON.new()  # parse_string と違い、読めない時にエラーを印字しない
	var doc: Variant = json.data if json.parse(FileAccess.get_file_as_string(path)) == OK else null
	if not valid(doc):
		var dst := broken_path()
		if FileAccess.file_exists(dst):
			DirAccess.remove_absolute(dst)
		DirAccess.rename_absolute(path, dst)
		broken = true
		data = fresh()
		save()
		return
	data = doc
	var s: Dictionary = data["settings"]  # 足りない設定は既定で埋める(版を上げずに設定を足した時のため)
	for k: String in fresh()["settings"]:
		if not s.has(k):
			s[k] = fresh()["settings"][k]


static func _num(v: Variant) -> bool:
	return typeof(v) in [TYPE_INT, TYPE_FLOAT]


## 形を見る(版・記録の数・設定の型・キー)。
static func valid(doc: Variant) -> bool:
	if typeof(doc) != TYPE_DICTIONARY or not _num(doc.get("version")) or int(doc["version"]) != VERSION:
		return false
	for k: String in ["normal", "daily", "settings", "keymap"]:
		if typeof(doc.get(k)) != TYPE_DICTIONARY:
			return false
	var n: Dictionary = doc["normal"]
	if not (_num(n.get("best_ticks")) and _num(n.get("best_combo")) and _num(n.get("areas"))):
		return false
	for day: Variant in doc["daily"]:
		var r: Variant = doc["daily"][day]
		if typeof(r) != TYPE_DICTIONARY or not (_num(r.get("ticks")) and _num(r.get("gems")) and _num(r.get("combo"))):
			return false
	var s: Dictionary = doc["settings"]
	if s.has("sfx") and not _num(s["sfx"]):
		return false
	if s.has("shake") and not str(s["shake"]) in SHAKES:
		return false
	if s.has("flash") and typeof(s["flash"]) != TYPE_BOOL:
		return false
	for a: Variant in doc["keymap"]:
		if not a in ACTIONS or not _num(doc["keymap"][a]) or int(doc["keymap"][a]) <= 0:
			return false
	return true


## 書く。.tmp に書いてから置き換える(書いている途中で落ちても前の保存が残る)。書けたら真。
func save() -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("保存を書けない: %s" % tmp)
		return false
	f.store_string(JSON.stringify(data, "\t", false))  # 鍵を並べ替えない(先頭に version。共通 §3)
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	return DirAccess.rename_absolute(tmp, path) == OK


func setting(key: String) -> Variant:
	return data["settings"][key]


func set_setting(key: String, value: Variant) -> void:
	data["settings"][key] = value
	save()


func normal() -> Dictionary:
	return data["normal"]


## 今日の潜りの、その日の記録(無ければ空)。
func daily(day: String) -> Dictionary:
	return data["daily"].get(day, {})


## 底に着いた潜りを記録して書く(途中でやめた潜りは記録しない)。{time: 最速の新記録か, combo: 最大連鎖の新記録か}。
## mode が daily なら day の記録(時間は短い方・宝石と連鎖は多い方)、normal なら最速と最大連鎖。areas は潜りの区域の数。
func record_dive(mode: String, day: String, ticks: int, gems: int, combo: int, areas: int) -> Dictionary:
	var out := {"time": false, "combo": false}
	if mode == "daily":
		var old := daily(day)
		var r := {"ticks": ticks, "gems": gems, "combo": combo}
		if not old.is_empty():  # json から読んだ数は float なので int にそろえて比べる
			out["time"] = ticks < int(old["ticks"])
			out["combo"] = combo > int(old["combo"])
			r = {"ticks": mini(ticks, int(old["ticks"])), "gems": maxi(gems, int(old["gems"])), "combo": maxi(combo, int(old["combo"]))}
		else:
			out = {"time": true, "combo": combo > 0}
		data["daily"][day] = r
		var days: Array = data["daily"].keys()
		days.sort()  # 鍵は YYYY-MM-DD なので文字の順 = 日付の順
		for i in maxi(days.size() - B.DAILY_KEEP_DAYS, 0):
			data["daily"].erase(days[i])
	else:
		var n: Dictionary = data["normal"]
		if int(n["areas"]) != areas:  # 区域の数が違う潜りの時間とは比べない
			n["best_ticks"] = 0
			n["areas"] = areas
		out["time"] = int(n["best_ticks"]) == 0 or ticks < int(n["best_ticks"])
		out["combo"] = combo > int(n["best_combo"])
		if out["time"]:
			n["best_ticks"] = ticks
		n["best_combo"] = maxi(combo, int(n["best_combo"]))
	save()
	return out


func keymap() -> Dictionary:
	return data["keymap"]


## キーボードのキーを変える(ゲームパッドは変えない)。
func set_key(action: String, keycode: int) -> void:
	data["keymap"][action] = keycode
	save()


func reset_keys() -> void:
	data["keymap"] = {}
	save()
