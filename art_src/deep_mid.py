# 奥の背景の近い層: 穴の左右の端を通る管と、壁から出た梁・灯り・垂れた綱(背景は透明。1 枚の静止画)。
# 遠い層(deep_far.py)と同じ 14 m × 18 m。管は上下に抜け、継ぎ目の輪は 3 m ごと(18 m で 1 周)なので、縦に並べてもつながる。
# 真ん中は空けて、遊ぶ所(下から来る敵と足場)と張り合わないようにする。
from palette import PALETTE as P

W, H = 14.0, 18.0
PIPES = ((0.7, 0.28), (1.5, 0.18), (12.3, 0.16), (13.1, 0.3))  # (x, 半径)


def build(kit):
    s = kit.shape
    for i, (x, r) in enumerate(PIPES):
        s("cyl", f"pipe{i}", (r, H + 6), (x, 0.3, H / 2), P["metal"])
        for k in range(7):  # z = 0, 3, ..., 18(上と下の端の輪は半分ずつ写る)
            s("cyl", f"flange{i}_{k}", (r + 0.07, 0.16), (x, 0.3, 3.0 * k), P["rust"])
    # 梁(左は低い所、右は高い所)。先に灯り、途中から綱
    for i, (x0, x1, z) in enumerate(((-0.5, 4.2, 5.2), (9.8, W + 0.5, 12.6))):
        s("box", f"beam{i}", (x1 - x0, 0.3, 0.32), ((x0 + x1) / 2, 0.0, z), P["rust"])
        tip = x1 - 0.3 if i == 0 else x0 + 0.3
        s("box", f"lamp_box{i}", (0.34, 0.3, 0.2), (tip, -0.05, z - 0.24), P["metal"])
        s("ball", f"lamp{i}", (0.13, 0.12, 0.1), (tip, -0.12, z - 0.36), P["lamp"], line=None, steps=(1, 1, 1))
        rope_x = (x0 + x1) / 2 + (0.6 if i == 0 else -0.6)
        s("cyl", f"rope{i}", (0.035, 2.4), (rope_x, -0.05, z - 1.35), P["metal"], line=None)
        s("box", f"hook{i}", (0.18, 0.12, 0.22), (rope_x, -0.05, z - 2.6), P["rust"])
    return {
        "size_px": (1120, 1440),
        "center_m": (W / 2, H / 2),
        "pivot_m": (0.0, 0.0),
        "animations": {"still": {"start": 1, "end": 1, "step": 1, "loop": False}},
    }
