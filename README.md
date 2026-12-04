# PitPlunge(仮称)

> **開発の状況: Phase 0、まだ遊べない、名前は仮称。**
> いまあるのは、Godot のプロジェクト・Windows の exe の書き出し・テスト・Blender で描いた丸いロボ(転がる・跳ぶ・踏む)と奥の背景の 2 層を Godot で動かす通り道だけです。

深い縦穴を落ちながら敵を踏んで跳ね、着地せずに踏み続けて連鎖を伸ばすアクションゲーム。画面は横長のまま、真ん中の穴を縦に落ちていきます。Windows 用。絵は Blender の台本で作ります。

![Blender の台本で描いた丸いロボの 3 つの動き(上から 跳ぶ・転がる・踏む)。2 倍の大きさで描いた物](docs/phase0-robot.png)

![奥の背景の 2 層(岩壁と結晶・管と梁)を深さを変えて重ね、穴の所を等倍で 6 枚並べた合成の画像。左上から右へ、2 段目へ、深さが 300 px ずつ進む。ロボは画面の上から 30% に重ねた。実際の画面ではなく Image の合成](docs/phase0-deep.png)

## 動かすのに要る物

| 物 | 版 |
|---|---|
| Godot | 4.7.2(Windows の書き出しテンプレートも) |
| Blender | 4.2 LTS(絵を作り直す時だけ) |
| Python | 3.11 以上と Pillow(絵をシートにまとめる時だけ) |

Godot と Blender の場所は環境変数 `GODOT`・`BLENDER` で渡します(無ければ PATH の `godot`・`blender`)。どのコマンドも窓を出しません。

```
python tools/gd.py import     # 最初に 1 回(取り込み)
python tools/gd.py test       # テスト
python tools/gd.py export     # build/PitPlunge.exe を作る
python tools/gd.py smoke      # 書き出した exe を窓なしで 1 秒動かし、終了コード 0 を確かめる
python tools/gd.py art        # Blender で描き出し(art_out/)、シートにまとめる(assets/sprites/)
python tools/gd.py run res://tools/deep_strip.gd docs/phase0-deep.png   # 奥の背景の確認画像
```

## 作り

```
core/        画面に依存しないロジック(乱数・調整値・文言)
ui/          画面。シートの読み込み(sprites.gd)・足元で立たせる絵(actor.gd)・穴と奥の背景(deep_view.gd)
art_src/     Blender の台本(robot.py・deep_far.py・deep_mid.py)と色の表(palette.py)
tools/art/   render.py(Blender で描き出す)・pack.py(シートと表にまとめる)
assets/sprites/  シートの PNG とコマの表の JSON
tests/       自前のテストランナー(python tools/gd.py test)
```

絵は「台本で形と動きを組む → 背景透過の連番を描き出す → 1 枚のシートとコマの表(足元の点・印)にまとめる → Godot が起動時に読む」の流れです。2 倍の大きさで描き、画面では半分に縮めて出します(1 m = 1 マス = 40 px)。ロボは骨を使わず、体のつぶれ・伸びと車輪・アンテナ・目の動きにキーを打って作っています。奥の背景は縦に繰り返す 2 枚の絵で、遠い層ほどゆっくり流します。

## ライセンス

MIT(LICENSE)。
