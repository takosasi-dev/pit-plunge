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
}


static func color(key: String) -> Color:
	return Color(PALETTE[key])
