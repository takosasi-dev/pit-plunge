# 奥の背景の遠い層: 穴の奥の岩壁と光る結晶(1 枚の静止画)。穴の幅 14 m × 高さ 18 m(画面の 1 画面ぶん)を描く。
# 縦に並べて流すので、上下の端がつながる(端にかかる岩と結晶は 18 m 上下にも同じ物を置く)。乱数は種を固定する。
import random

from palette import PALETTE as P

W, H = 14.0, 18.0


def _wrap(z, margin=2.0):
    """端にかかる物は 1 周ずれた所にも置く。"""
    return [z] + ([z + H] if z < margin else []) + ([z - H] if z > H - margin else [])


def build(kit):
    s = kit.shape
    rnd = random.Random(7)
    s("box", "back", (W + 2, 0.2, H + 4), (W / 2, 1.2, H / 2), P["backrock"], line=None)
    tones = (P["rock"], P["rock2"], P["rock3"])
    for i in range(110):
        size = (rnd.uniform(0.9, 2.6), rnd.uniform(0.4, 0.9), rnd.uniform(0.6, 1.6))
        x, y, z = rnd.uniform(-0.5, W + 0.5), rnd.uniform(0.2, 0.9), rnd.uniform(0, H)
        rot = (rnd.uniform(-25, 25), rnd.uniform(-40, 40), rnd.uniform(-25, 25))
        tone = rnd.choice(tones)
        for k, zz in enumerate(_wrap(z)):
            s("box", f"rock{i}_{k}", size, (x, y, zz), tone, line=P["backrock"], rot=rot)
    for i in range(16):
        x, z = rnd.uniform(0.5, W - 0.5), rnd.uniform(0, H)
        tilts = [rnd.uniform(-45, 45) for _ in range(3)]
        for k, zz in enumerate(_wrap(z)):
            for j, t in enumerate(tilts):
                s("cone", f"crystal{i}_{k}_{j}", (0.1 + 0.03 * j, 0.35 + 0.15 * j), (x + 0.12 * (j - 1), -0.1, zz), P["crystal"],
                  line=None, rot=(0, t, 0), steps=(1, 1, 1))
    return {
        "size_px": (1120, 1440),
        "center_m": (W / 2, H / 2),
        "pivot_m": (0.0, 0.0),
        "animations": {"still": {"start": 1, "end": 1, "step": 1, "loop": False}},
    }
