# 画面の色の表。art_src/palette.py の PALETTE と同じ値を持つ(共通 §5.2。tests/test_art.gd が食い違いを見る)。
# 写し元: knock-chain の ui/kit.gd(コミット 242bcba)。色はこのゲームの物。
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


static func color(key: String) -> Color:
	return Color(PALETTE[key])
