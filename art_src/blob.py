# 柔らかい敵 blob の形と動き(歩く)。render.py が build(kit) を呼ぶ。右(+X)を向く。左向きは Godot の flip_h。
# 低い丸屋根の体に目が 2 つ。足元を親の原点にして、弾む(つぶれ・伸び)。幅 0.9 m・高さ 0.7 m(当たりの箱 36 × 28 px と同じ大きさ。当たりは balance.gd)。
from palette import PALETTE as P


def build(kit):
    s = kit.shape
    root = kit.empty("blob")
    s("ball", "body", (0.45, 0.4, 0.36), (0, 0, 0.36), P["blob"], parent=root)
    for i, (x, y) in enumerate(((0.15, -0.36), (0.33, -0.26))):
        s("ball", f"eye{i}", (0.08, 0.04, 0.09), (x, y, 0.47), P["eye_white"], parent=root, steps=(1, 1, 1))
        s("ball", f"pupil{i}", (0.04, 0.03, 0.05), (x + 0.03, y - 0.03, 0.46), P["line"], line=None, parent=root)

    one = (1, 1, 1)
    # 歩く(1〜12): 前へのめって弾む
    for f, sq, lean in ((1, one, 0), (4, (1.08, 1, 0.9), 6), (7, (0.95, 1, 1.07), 0), (10, (1.08, 1, 0.9), 6), (13, one, 0)):
        kit.key(root, f, rot=(0, lean, 0), scale=sq)

    return {
        "size_px": (96, 96),
        "center_m": (0.05, 0.42),
        "pivot_m": (0.0, 0.0),
        "animations": {"walk": {"start": 1, "end": 12, "step": 2, "loop": True}},
    }
