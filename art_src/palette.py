# PitPlunge の色の表(Blender の台本が使う)。ui/kit.gd の PALETTE と同じ値を持つ(共通 §5.2。tests/test_art.gd が食い違いを見る)。
# 写し元: knock-chain の art_src/palette.py(コミット 242bcba)。色はこのゲームの物。変えたら両方を直す。
PALETTE = {
    "body": "#F2862E",  # ロボの主の色
    "hub": "#C9D3DA",  # 横の車輪の板
    "bolt": "#3C4652",  # ボルト・アンテナの棒
    "mark": "#F4D23C",  # 車輪の印(回っているのが分かるように 1 つだけ)
    "visor": "#1E2A3A",
    "eye": "#7FF5FF",
    "tip": "#FF4B5C",  # アンテナの先
    "line": "#1A1420",  # 輪郭
    "backrock": "#1C1A2A",  # 奥の背景: 岩壁の地
    "rock": "#3A3550",
    "rock2": "#2F2B44",
    "rock3": "#4A4364",
    "crystal": "#6FE3D8",
    "metal": "#5A6470",
    "rust": "#8A5A3C",
    "lamp": "#FFC66B",
    "shaft_bg": "#12101A",  # 画面: 穴の中の地
    "band": "#1B1826",  # 画面: 左右の帯
    "blob": "#7FC8A9",  # 柔らかい敵(Phase 1)
    "eye_white": "#F6F1E7",
    "urchin": "#C04A6A",  # とげの敵の体(Phase 1)
    "spike": "#F2B8C6",  # とげ
}
