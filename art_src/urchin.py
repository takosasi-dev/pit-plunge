# とげの敵 urchin の形と動き(じっとしている。とげがゆっくり回り、少し脈打つ)。render.py が build(kit) を呼ぶ。
# 丸い体のまわりに 12 本のとげ。足元を親の原点にする。とげの先まで幅 0.92 m(当たりの箱は 34 × 34 px。当たりは balance.gd)。
# とげは 30 度おきなので、30 度回すと最初の形に戻る(繰り返しのつなぎ目が見えない)。
import math

from palette import PALETTE as P

CZ = 0.42  # 体の中心の高さ(m)


def build(kit):
    s = kit.shape
    root = kit.empty("urchin")
    spin = kit.empty("spin", (0, 0, CZ), root)
    for i in range(12):
        a = 30 * i
        d = 0.33
        s("cone", f"spike{i}", (0.075, 0.24), (d * math.cos(math.radians(a)), 0.02, d * math.sin(math.radians(a))),
          P["spike"], rot=(0, 90 - a, 0), parent=spin)
    s("ball", "body", (0.27, 0.27, 0.27), (0, 0, CZ), P["urchin"], parent=root)
    for i, x in enumerate((-0.09, 0.09)):  # 怒った目(内側が下がる)
        s("box", f"brow{i}", (0.1, 0.04, 0.035), (x, -0.25, CZ + 0.05), P["line"], line=None, rot=(0, -20 if x < 0 else 20, 0), parent=root)

    # じっとしている(1〜12): とげが 30 度回り、少し膨らんで戻る
    for f, sq in ((1, (1, 1, 1)), (7, (1.05, 1, 1.05)), (13, (1, 1, 1))):
        kit.key(root, f, scale=sq)
    kit.key(spin, 1, rot=(0, 0, 0))
    kit.key(spin, 13, rot=(0, 30, 0))
    kit.linear(spin)

    return {
        "size_px": (96, 96),
        "center_m": (0.0, 0.42),
        "pivot_m": (0.0, 0.0),
        "animations": {"idle": {"start": 1, "end": 12, "step": 2, "loop": True}},
    }
