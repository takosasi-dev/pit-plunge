# PitPlunge(仮称)

> **開発の状況: Phase 1(遊びの芯)。名前は仮称。**
> 動く・跳ぶ・踏む・連鎖・急降下・被弾と、敵 2 種(blob・urchin)、区域 1 の最初の 3 区画だけを遊べます。3 区画を抜けると頭へ戻ります。
> 宝石・ほかの敵・足場・壊せる床・区画を種で並べる・タイトルや設定の画面・保存は、まだありません。

深い縦穴を落ちながら敵を踏んで跳ね、着地せずに踏み続けて連鎖を伸ばすアクションゲーム。画面は横長のまま、真ん中の穴を縦に落ちていきます。Windows 用。絵は Blender の台本で作ります。

![区域 1 の 3 区画を、記録した入力で通した時の穴の中を 6 枚並べた合成の画像(奥の背景・壁・敵・ロボ。字と演出は入れていない)。実際の画面ではなく Image の合成](docs/phase1-screens.png)

## 操作

| 動作 | キーボード | ゲームパッド |
|---|---|---|
| 左右に動く(空中でも効く) | A / D | 左スティック・十字キー |
| 跳ぶ(地面から) | Space | A |
| 踏むボタン(踏む瞬間に押していれば高く跳ねる) | J | X |
| 急降下(空中で、下を押しながら踏むボタン) | S + J | 下 + X |
| 区域の頭からやり直す | R を長押し | Back を長押し |

- 敵を上から踏むと倒れて跳ね返り、連鎖が 1 増え、急降下が 1 溜まります(3 まで。左の帯の黄色の三角)。
- 着地すると連鎖が確定します(2 連鎖以上で右の帯に大きく出ます)。被弾すると連鎖は確定せずに消えます。
- 赤いとげの敵(urchin)は踏めません。急降下中は触れた敵を全部倒します。急降下は着地で終わります。
- 最初の区画だけは、敵に横から触れても痛くありません。体力(左の帯の赤い丸)が 0 になると区域の頭へ戻ります。

起動引数: `--shake=0|half|full`(画面の揺れ。既定は full)、`--no-flash`(白く光らせない)。例: `PitPlunge.exe -- --shake=0 --no-flash`。

## 動かすのに要る物

| 物 | 版 |
|---|---|
| Godot | 4.7.2(Windows の書き出しテンプレートも) |
| Blender | 4.2 LTS(絵を作り直す時だけ) |
| Python | 3.11 以上と Pillow(絵をシートにまとめる時だけ。効果音の合成は標準ライブラリだけ) |

Godot と Blender の場所は環境変数 `GODOT`・`BLENDER` で渡します(無ければ PATH の `godot`・`blender`)。どのコマンドも窓を出しません。

```
python tools/gd.py import     # 最初に 1 回(取り込み)
python tools/gd.py test       # テスト
python tools/gd.py export     # build/PitPlunge.exe を作る
python tools/gd.py smoke      # 書き出した exe を窓なしで起動し、区域 1 の 3 区画を記録のとおり自動で遊んで SMOKE_OK を見る
python tools/gd.py devsmoke   # 書き出さずに同じ smoke
python tools/gd.py art        # Blender で描き出し(art_out/)、シートにまとめる(assets/sprites/)
python tools/gen_sfx.py       # 仮の効果音を合成する(assets/sfx/)
python tools/gd.py run res://tools/api_probe.gd        # 使う Godot の API 名がこの版にあるか
python tools/gd.py run res://tools/draw_check.gd       # 画面の描く関数を、被弾・確定・体力 0 などの場面で回す
python tools/gd.py run res://tools/bench_step.gd       # world.step() 1 回の時間
python tools/gd.py run res://tools/chain_window.gd     # 区画 2 で 3 連鎖が出る、右を押す長さの幅
python tools/gd.py run res://tools/try_replay.gd "140:,1:J,30:R,200:" 10   # 入力の列を流して起きた事を見る(記録を作る道具)
python tools/gd.py run res://tools/chunk_map.gd docs/phase1-chunks.png     # 3 区画の地図と記録の道すじ
python tools/gd.py run res://tools/screen_strip.gd docs/phase1-screens.png # 穴の中の合成の画像
```

## 作り

```
core/        画面に依存しないロジック(1 tick = 1/120 秒)
  world.gd       1 回の潜りの全状態と step()・snapshot()・events()
  robot.gd       左右・跳ぶ・落ちる・急降下
  stomp.gd       踏む・急降下で倒す・被弾の判定(ここだけ)
  combo.gd       連鎖・着地で確定・被弾で失う
  enemy_kinds.gd 敵の種類と動き(blob・urchin)
  tiles.gd       穴のマス目と当たり
  shaft.gd       区画を並べて穴を作る(Phase 1 は固定の 3 枚)
  chunk_store.gd data/chunks と data/areas.json の読み込みと検査
  replay.gd      入力の記録を step ごとの入力に広げる
  balance.gd・strings.gd・rng.gd
data/        区画(chunks/1/*.json)・区域の並べ方(areas.json)・入力の記録(replays/area1.json)
ui/          画面(main.gd)・演出(fx.gd)・カメラ(camera.gd)・奥の背景(deep_view.gd)・シート(sprites.gd・actor.gd)
audio/       効果音の再生(sfx.gd)
art_src/     Blender の台本(robot.py・blob.py・urchin.py・deep_far.py・deep_mid.py)と色の表(palette.py)
tools/art/   render.py(Blender で描き出す)・pack.py(シートと表にまとめる)
tests/       自前のテストランナー(python tools/gd.py test)
```

区画 1 枚は 14 × 18 マス(1 マス 40 px、1 画面ぶん)。`#` が壁、`.` が空です。区域 1 の最初の 3 枚は決まった物を出します(1: 柔らかい敵を上から踏む、2: 踏み続けて連鎖を伸ばす、3: とげの敵は急降下で倒す)。

![区域 1 の 3 区画の地図(左から 1・2・3)。灰色が壁、緑が blob、赤が urchin。白の点が記録で通ったロボの道すじ、黄色の点は急降下中。緑の四角は踏んだ所、黄色の四角は急降下で倒した所](docs/phase1-chunks.png)

絵は「台本で形と動きを組む → 背景透過の連番を描き出す → 1 枚のシートとコマの表(足元の点・印)にまとめる → Godot が起動時に読む」の流れです。2 倍の大きさで描き、画面では半分に縮めて出します(1 m = 1 マス = 40 px)。ロボは骨を使わず、体のつぶれ・伸びと車輪・アンテナ・目の動きにキーを打って作っています。当たりの形は絵からは作らず、balance.gd の箱です。

![Blender の台本で描いた丸いロボの 6 つの動き(上から 急降下・被弾・待機・跳ぶ・転がる・踏む)](docs/phase1-robot.png)

![柔らかい敵 blob の歩く動き](docs/phase1-blob.png)

![とげの敵 urchin のじっとしている動き(とげがゆっくり回る)](docs/phase1-urchin.png)

## ライセンス

MIT(LICENSE)。
