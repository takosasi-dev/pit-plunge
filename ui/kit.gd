# 画面の色の表。art_src/palette.py の PALETTE と同じ値を持つ(共通 §5.2。tests/test_art.gd が食い違いを見る)。
# 字体と画面の見た目(theme・字・ボタン)もここ。写し元: knock-chain の ui/kit.gd(コミット 242bcba、字体と見た目は e399a71)。色はこのゲームの物。
extends RefCounted

const PALETTE := {
	"body": "#F2862E",
	"hub": "#C9D3DA",
	"bolt": "#3C4652",
	"mark": "#F4D23C",
	"visor": "#1E2A3A",
	"eye": "#7FF5FF",
	"tip": "#FF4B5C",
	"line": "#1A1420",
	"backrock": "#1C1A2A",
	"rock": "#3A3550",
	"rock2": "#2F2B44",
	"rock3": "#4A4364",
	"crystal": "#6FE3D8",
	"metal": "#5A6470",
	"rust": "#8A5A3C",
	"lamp": "#FFC66B",
	"shaft_bg": "#12101A",
	"band": "#1B1826",
	"blob": "#7FC8A9",
	"eye_white": "#F6F1E7",
	"urchin": "#C04A6A",
	"spike": "#F2B8C6",
}


# 画面だけの色(壁・字)
const C_WALL := Color("#564C72")  # 奥の背景の岩(rock 系)より明るくして、立てる所を分ける
const C_WALL_TOP := Color("#9A8CC4")
const C_LINE := Color("#1A1420")
const C_TEXT := Color("#F6F1E7")
const C_DIM := Color("#8A8299")
const C_HP := Color("#FF4B5C")
const C_DIVE := Color("#F4D23C")
const C_POPUP := Color("#F4D23C")
# Phase 2 の「形だけ」の絵の色(ui/shapes.gd。作り込みは Phase 5)
const C_PLATFORM := Color("#C9A46A")  # 足場: 木の板
const C_BREAK := Color("#7A6A58")  # 壊せる床: 壁より茶色く、ひびを入れる
const C_SPIKE := Color("#F2B8C6")  # とげの床(urchin のとげと同じ色)
const C_BAT := Color("#8E6BD8")
const C_SHELL := Color("#4FA3C8")
const C_SHELL_BELLY := Color("#E8D9A8")
const C_JELLY := Color(1.0, 0.55, 0.75, 0.75)
const C_TURRET := Color("#8A93A0")
const C_WARN := Color("#FF4B5C")  # turret の予兆
const C_SHOT := Color("#FF9A3C")
const C_GEM := Color("#7FF5FF")


# 画面(タイトル・休み部屋・結果・設定・一時停止)
const C_BG := Color("#14121C")
const C_SHADE := Color(0.06, 0.05, 0.09, 0.8)  # 一時停止で潜りの上に重ねる
const C_PANEL := Color("#2A2638")
const C_PANEL_FOCUS := Color("#3E3854")
const C_FOCUS := Color("#F4D23C")
const C_NEW := Color("#7FF5FF")

# 字体: Noto Sans JP を画面の字だけに絞った物(tools/subset_font.py)。太さは可変字体の wght で変える
const FONT_PATH := "res://assets/fonts/NotoSansJP-Subset.ttf"
static var _fonts := {}
static var _theme: Theme


static func color(key: String) -> Color:
	return Color(PALETTE[key])


static func font(weight: int = 500) -> Font:
	if not _fonts.has(weight):
		var fv := FontVariation.new()
		fv.base_font = load(FONT_PATH)
		fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		_fonts[weight] = fv
	return _fonts[weight]


static func _box(bg: Color, border: Color, width: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(10)
	s.content_margin_left = 24
	s.content_margin_right = 24
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s


## 画面の Control に掛ける見た目(字体・ボタンの 4 つの状態)。選んでいるボタンは黄色の枠(キーボードとゲームパッドで今どこかが分かる)。
static func theme() -> Theme:
	if _theme == null:
		_theme = Theme.new()
		_theme.default_font = font(500)
		_theme.default_font_size = 28
		_theme.set_stylebox("normal", "Button", _box(C_PANEL, C_PANEL, 0))
		_theme.set_stylebox("hover", "Button", _box(C_PANEL_FOCUS, C_FOCUS, 4))
		_theme.set_stylebox("focus", "Button", _box(Color(0, 0, 0, 0), C_FOCUS, 4))
		_theme.set_stylebox("pressed", "Button", _box(C_FOCUS, C_FOCUS, 4))
		_theme.set_stylebox("disabled", "Button", _box(C_PANEL, C_PANEL, 0))
		_theme.set_color("font_color", "Button", C_TEXT)
		_theme.set_color("font_hover_color", "Button", C_FOCUS)
		_theme.set_color("font_focus_color", "Button", C_FOCUS)
		_theme.set_color("font_pressed_color", "Button", C_LINE)
		_theme.set_color("font_disabled_color", "Button", C_DIM)
		_theme.set_color("font_color", "Label", C_TEXT)
	return _theme


static func label(text: String, size: int, col: Color = C_TEXT, weight: int = 500) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", font(weight))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l


## ボタン。node_name は --smoke とテストが目印にする名前。
static func button(node_name: String, text: String, size: int = 30, min_w: float = 460.0) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(min_w, 0)
	b.add_theme_font_size_override("font_size", size)
	return b
