# 自分(丸いロボ)の形と動き(転がる・跳ぶ・踏む・待機・急降下・被弾。後の 3 つは Phase 1 で足した)。render.py が build(kit) を呼ぶ。右(+X)を向く。左向きは Godot の flip_h。
# 骨は使わず、親の空の物の大きさ(つぶれ・伸び)と、横の車輪・アンテナ・目の回りと大きさにキーを打つ(仕様書 §4 の 4)。
# 足元(地面に触れる点)を親の原点にして、つぶれても足元が動かないようにする。直径 0.9 m(画面で 36 px)。
from palette import PALETTE as P

R = 0.45  # 体の半径(m)


def build(kit):
    s = kit.shape
    root = kit.empty("robot")
    s("ball", "body", (R, R * 0.93, R), (0, 0, R), P["body"], parent=root)
    s("ball", "visor", (0.2, 0.32, 0.22), (0.3, 0, 0.53), P["visor"], parent=root)
    eye = kit.empty("eye_root", (0.45, -0.15, 0.56), root)
    s("ball", "eye", (0.075, 0.05, 0.1), (0, 0, 0), P["eye"], line=None, parent=eye, steps=(1, 1, 1))
    # 横の車輪(手前 = -Y)。転がると回る。上に黄色の印を 1 つ置き、回る向きが見えるようにする
    hub = kit.empty("hub_root", (0, -0.4, R), root)
    s("cyl", "hub", (0.21, 0.08), (0, 0, 0), P["hub"], rot=(90, 0, 0), parent=hub)
    s("ball", "cap", (0.06, 0.04, 0.06), (0, -0.05, 0), P["bolt"], line=None, parent=hub)
    s("box", "mark", (0.06, 0.04, 0.1), (0, -0.05, 0.13), P["mark"], line=None, parent=hub)
    for i, (x, z) in enumerate(((-0.113, -0.065), (0.113, -0.065))):
        s("ball", f"bolt{i}", (0.04, 0.03, 0.04), (x, -0.05, z), P["bolt"], line=None, parent=hub)
    # アンテナ(頭の少し後ろ)。根元で揺れる
    ant = kit.empty("ant_root", (-0.06, 0, 0.86), root)
    s("cyl", "stalk", (0.03, 0.22), (0, 0, 0.1), P["hub"], parent=ant)
    s("ball", "tip", (0.06, 0.06, 0.06), (0, 0, 0.24), P["tip"], parent=ant)

    one = (1, 1, 1)
    # 転がる(1〜24): 車輪が 1 周(一定の速さ)・少し前へ傾く・2 回弾む
    for f, sq, a in ((1, one, -14), (7, (1.05, 1, 0.95), -8), (13, one, -14), (19, (1.05, 1, 0.95), -8), (25, one, -14)):
        kit.key(root, f, rot=(0, 7, 0), scale=sq)
        kit.key(ant, f, rot=(0, a, 0))
    kit.key(hub, 1, rot=(0, 0, 0))
    kit.key(hub, 25, rot=(0, 360, 0))
    kit.key(eye, 1, scale=one)
    # 跳ぶ(31〜47): 縮んで溜める → 縦に伸びて飛び出す(35 に印 launch)→ 丸に戻る
    for f, sq, a, h in ((31, one, 0, 0), (33, (1.22, 1, 0.78), 14, 0), (35, (0.8, 1, 1.24), -12, 25),
                        (39, (0.92, 1, 1.1), 8, 50), (43, (1.02, 1, 0.98), -4, 70), (47, one, 0, 80)):
        kit.key(root, f, rot=(0, 0, 0), scale=sq)
        kit.key(ant, f, rot=(0, a, 0))
        kit.key(hub, f, rot=(0, h, 0))
    kit.key(eye, 31, scale=one)
    # 踏む(51〜65): 伸びて落ちてくる → 当たって平たくつぶれ、目をつぶる(53 に印 stomp)→ 伸びて跳ね返る → 丸に戻る
    for f, sq, a, e in ((51, (0.9, 1, 1.12), 8, one), (53, (1.36, 1, 0.62), -22, (1, 1, 0.3)), (55, (1.2, 1, 0.8), -10, (1, 1, 0.3)),
                        (57, (0.84, 1, 1.2), 14, one), (61, (1.06, 1, 0.95), -6, one), (65, one, 0, one)):
        kit.key(root, f, rot=(0, 0, 0), scale=sq)
        kit.key(ant, f, rot=(0, a, 0))
        kit.key(eye, f, scale=e)
    kit.key(hub, 51, rot=(0, 0, 0))
    # 待機(71〜94): ゆっくり息をする・アンテナが揺れる・1 回まばたき
    for f, sq, a in ((71, one, 0), (77, (1.03, 1, 0.97), 6), (83, one, 0), (89, (1.03, 1, 0.97), -6), (95, one, 0)):
        kit.key(root, f, rot=(0, 0, 0), scale=sq)
        kit.key(ant, f, rot=(0, a, 0))
    for f, e in ((71, one), (84, one), (86, (1, 1, 0.15)), (88, one), (95, one)):
        kit.key(eye, f, scale=e)
    kit.key(hub, 71, rot=(0, 0, 0))
    kit.key(hub, 95, rot=(0, 0, 0))
    # 急降下(101〜108): 縦に伸びて目を細め、アンテナが風であおられ、車輪が速く回る
    for f, sq, a in ((101, (0.78, 1, 1.28), -25), (103, (0.76, 1, 1.3), -14), (105, (0.74, 1, 1.33), -28),
                     (107, (0.76, 1, 1.3), -14), (109, (0.78, 1, 1.28), -25)):
        kit.key(root, f, rot=(0, 0, 0), scale=sq)
        kit.key(ant, f, rot=(0, a, 0))
    kit.key(eye, 101, scale=(1, 1, 0.45))
    kit.key(eye, 109, scale=(1, 1, 0.45))
    kit.key(hub, 101, rot=(0, 0, 0))
    kit.key(hub, 109, rot=(0, 360, 0))
    # 被弾(115〜127): 横につぶれて後ろへ傾き、目をぎゅっとつぶる → 戻る
    for f, sq, tilt, a, e in ((115, (1.25, 1, 0.75), -18, 30, (1, 1, 0.2)), (119, (0.9, 1, 1.1), -12, -20, (1, 1, 0.2)),
                              (123, (1.04, 1, 0.96), -4, 8, one), (127, one, 0, 0, one)):
        kit.key(root, f, rot=(0, tilt, 0), scale=sq)
        kit.key(ant, f, rot=(0, a, 0))
        kit.key(eye, f, scale=e)
    kit.key(hub, 115, rot=(0, 0, 0))
    kit.key(hub, 127, rot=(0, 0, 0))
    kit.linear(hub)

    return {
        "size_px": (160, 160),
        "center_m": (0.05, 0.75),  # 画の中心。足元(0, 0)は上から 140 px
        "pivot_m": (0.0, 0.0),
        "animations": {
            "roll": {"start": 1, "end": 24, "step": 2, "loop": True},
            "jump": {"start": 31, "end": 47, "step": 2, "loop": False, "marks": {"launch": 35}},
            "stomp": {"start": 51, "end": 65, "step": 2, "loop": False, "marks": {"stomp": 53}},
            "idle": {"start": 71, "end": 94, "step": 2, "loop": True},
            "dive": {"start": 101, "end": 108, "step": 2, "loop": True},
            "hurt": {"start": 115, "end": 127, "step": 2, "loop": False},
        },
    }
