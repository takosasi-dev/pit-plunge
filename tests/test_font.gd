# 字体のテスト: strings.gd の全部の文言と、core/・ui/・save/ の文字列リテラル(区画の検査の理由も画面に出る)の全部の字が、同梱の字体にある。
# 画面の Control の既定の字体(project.godot)と、潜りの帯の字を描く Kit.font() がその字体を使い、ThemeDB の既定の字体で描く所が無い。
# 写し元: knock-chain の tests/test_font.gd(コミット e399a71)。見る文字列を tools/subset_font.py と同じフォルダに広げた。
extends "res://tests/suite.gd"

const S := preload("res://core/strings.gd")
const Kit := preload("res://ui/kit.gd")
const SOURCES := ["res://core", "res://ui", "res://save"]  # tools/subset_font.py の SOURCES と同じ


## 定数の値から文字列を全部集める(辞書の値と鍵・配列の中も)。
static func texts_of(v: Variant, out: Array) -> void:
	match typeof(v):
		TYPE_STRING:
			out.append(v)
		TYPE_ARRAY:
			for x: Variant in v:
				texts_of(x, out)
		TYPE_DICTIONARY:
			for k: Variant in v:
				texts_of(k, out)
				texts_of(v[k], out)


## フォルダの .gd の文字列リテラル(subset_font.py と同じ正規表現)。
static func literals() -> Array:
	var re := RegEx.create_from_string("\"((?:[^\"\\\\\\n]|\\\\.)*)\"")
	var out: Array = []
	for dir: String in SOURCES:
		for f: String in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				for m: RegExMatch in re.search_all(FileAccess.get_file_as_string(dir.path_join(f))):
					out.append(m.get_string(1))
	return out


func test_every_string_char_in_font() -> bool:
	var font := load(Kit.FONT_PATH) as FontFile
	ok(font != null, "字体を読める")
	var texts: Array = []
	texts_of((S as Script).get_script_constant_map().values(), texts)
	ok(texts.size() > 60, "文言を集めた: %d" % texts.size())
	var lits := literals()
	ok(lits.any(func(t: String) -> bool: return "INV-3" in t), "区画の検査の理由も集めた")
	texts.append_array(lits)
	var missing := {}
	for t: String in texts:
		for ch in t:
			var code := ch.unicode_at(0)
			if code >= 0x20 and not font.has_char(code):
				missing[ch] = true
	eq("".join(missing.keys()), "", "字体に無い字(python tools/subset_font.py を回し直す)")
	return true


func test_fonts_wired() -> bool:
	eq(ProjectSettings.get_setting("gui/theme/custom_font"), Kit.FONT_PATH, "画面の既定の字体")
	var fv := Kit.font(700) as FontVariation
	ok(fv != null and fv.base_font.resource_path == Kit.FONT_PATH, "帯の字の字体")
	eq(Kit.theme().default_font, Kit.font(500), "画面の見た目の字体")
	for f: String in DirAccess.get_files_at("res://ui"):
		if f.ends_with(".gd"):
			ok(not "fallback_font" in FileAccess.get_file_as_string("res://ui".path_join(f)), "%s が既定の字体で描かない" % f)
	return true
