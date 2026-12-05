# PitPlunge(仮称)

> **開発の状況: Phase 2(敵 6 種・足場・壊せる床・宝石・区画を種で並べる)。名前は仮称。**
> 区域 1(決まった最初の 3 区画と、候補 6 枚を種で並べた 6 区画、合わせて 9 区画)を遊べます。抜けると頭へ戻ります。
> 新しい敵 4 種・足場・壊せる床・とげの床・宝石・弾は形だけの絵です(作り込みは Phase 5)。休み部屋・区域 2〜4・タイトルや設定の画面・保存・今日の潜りは、まだありません。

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
- 赤いとげの敵(urchin)は踏めません。急降下中は触れた敵を全部倒します。急降下は着地で終わり、壊せる床を割って進みます。
- 倒した敵は宝石を落とします(少し待つと拾えます)。連鎖の途中で拾った宝石は保留になり、着地で「保留 × 連鎖数」が入ります(右の帯)。被弾すると保留は消えます。
- 最初の区画だけは、敵に横から触れても痛くありません。体力(左の帯の赤い丸)が 0 になると区域の頭へ戻ります(割った床・敵・宝石も戻ります)。

### 敵

| 敵 | 見た目(Phase 2 は形だけ) | 動き | 倒し方 |
|---|---|---|---|
| blob | 緑のしずく(Blender の絵) | 床を左右に歩く | 上から踏む |
| bat | 紫の丸と羽 | 宙を 8 の字にふらつく | 上から踏む |
| urchin | 赤いとげ玉(Blender の絵) | 動かない | 急降下だけ(踏むと痛い) |
| shell | 青い殻 | 床を歩く | 1 回踏むとひっくり返って止まり(連鎖に数える)、2 回目で倒れる |
| jelly | 桃色のくらげ | 宙に浮いて上下に揺れる | 倒れない。踏むと高く跳ねる(連鎖に数えないが、途切れもしない)。急降下は素通り |
| turret | 灰色の砲台 | 壁に付き、ロボが近いと横へ弾を撃つ。撃つ前に砲口が赤く点滅する | 急降下だけ(踏むと痛い) |

### マス

| マス | 見た目 | 決まり |
|---|---|---|
| 壁 | 紫の岩 | 通れない |
| 足場 | 黄土色の板 | 上に立てる。下と横からは抜けられる |
| 壊せる床 | ひびの入った茶色の床 | 立てる。急降下で割れる |
| とげの床 | 桃色のとげ | 乗ると痛い(急降下中でも) |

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
python tools/gd.py smoke      # 書き出した exe を窓なしで起動し、記録 9 本(区域 1 の 3 区画・急降下 0 で入る区画 3・Phase 2 の物を見せる区画 6 枚・種で組む本番の道)を自動で遊んで SMOKE_OK を見る
python tools/gd.py devsmoke   # 書き出さずに同じ smoke
python tools/gd.py art        # Blender で描き出し(art_out/)、シートにまとめる(assets/sprites/)
python tools/gen_sfx.py       # 仮の効果音を合成する(assets/sfx/)
python tools/gd.py run res://tools/api_probe.gd        # 使う Godot の API 名がこの版にあるか
python tools/gd.py run res://tools/draw_check.gd       # 画面の描く関数を、被弾・確定・体力 0 などの場面で回す
python tools/gd.py run res://tools/bench_step.gd       # world.step() 1 回の時間
python tools/gd.py run res://tools/chain_window.gd     # 区画 2 で 3 連鎖が出る、右を押す長さの幅
python tools/gd.py run res://tools/try_replay.gd "140:,1:J,30:R,200:" 10   # 入力の列を流して起きた事を見る(記録を作る道具)
python tools/gd.py run res://tools/check_chunks.gd   # 同梱の区画の検査(形と、上の口から下の口まで通れるか)
python tools/gd.py run res://tests/walk_all.gd --seeds 1-500   # 500 の種の穴を組み立てて、底まで通れるか
python tools/gd.py run res://tools/try_replay.gd "300:" 10 a1_bats         # 3 つ目の引数で積む区画を指定できる
python tools/gd.py run res://tools/chunk_map.gd docs/phase2-chunks.png p2_bats,p2_shells,p2_jelly,p2_turret,p2_break,p2_spikes   # 区画の地図と記録の道すじ
python tools/gd.py run res://tools/screen_strip.gd docs/phase1-screens.png # 穴の中の合成の画像
```

## 作り

```
core/        画面に依存しないロジック(1 tick = 1/120 秒)
  world.gd       1 回の潜りの全状態と step()・snapshot()・events()
  robot.gd       左右・跳ぶ・落ちる・急降下
  stomp.gd       踏む・急降下で倒す・被弾の判定(ここだけ)
  combo.gd       連鎖・宝石の保留・着地で確定・被弾で失う
  enemy_kinds.gd 敵 6 種の決まりと動き・turret の弾
  tiles.gd       穴のマス目(壁・足場・壊せる床・とげの床)と当たり
  shaft.gd       区画を並べて穴を作る(固定の区画と、候補から種で選んだ区画)
  chunk_store.gd data/chunks と data/areas.json の読み込みと形の検査
  walk.gd        区画を上の口から下の口まで通れるかの検査
  replay.gd      入力の記録を step ごとの入力に広げる・記録の expect の確かめ
  balance.gd・strings.gd・rng.gd
data/        区画(chunks/1/*.json)・区域の並べ方(areas.json)・入力の記録(replays/*.json。smoke とテストが流す)
ui/          画面(main.gd)・形だけの絵(shapes.gd)・演出(fx.gd)・カメラ(camera.gd)・奥の背景(deep_view.gd)・シート(sprites.gd・actor.gd)
audio/       効果音の再生(sfx.gd)
art_src/     Blender の台本(robot.py・blob.py・urchin.py・deep_far.py・deep_mid.py)と色の表(palette.py)
tools/art/   render.py(Blender で描き出す)・pack.py(シートと表にまとめる)
tests/       自前のテストランナー(python tools/gd.py test)と walk_all.gd
```

区画 1 枚は 14 × 18 マス(1 マス 40 px、1 画面ぶん)。`#` が壁、`.` が空、`-` が足場、`x` が壊せる床、`*` がとげの床です。区域 1 の最初の 3 枚は決まった物を出します(1: 柔らかい敵を上から踏む、2: 踏み続けて連鎖を伸ばす、3: とげの敵は急降下で倒す)。残りは `data/areas.json` の候補から種で重ならないように選びます(同じ種なら同じ穴)。どの区画も「入る時に急降下 0 で、区画の中で踏んで溜めた分だけ使って、上の口のどの列からでも下の口へ抜けられる」ことを検査しています。

![Phase 2 の候補の区画 6 枚の地図(左から bats・shells・jelly・turret・break・spikes)。灰色が壁、黄土の線が足場、茶色が壊せる床(暗い所は記録で割った所)、桃色がとげの床、色の箱が敵。白の点が記録で通ったロボの道すじ、黄色は急降下中。緑は踏んだ所、黄は急降下で倒した所、水色は jelly で跳ねた所、赤は被弾](docs/phase2-chunks.png)

![区域 1 の 3 区画の地図(左から 1・2・3)。灰色が壁、緑が blob、赤が urchin。白の点が記録で通ったロボの道すじ、黄色の点は急降下中。緑の四角は踏んだ所、黄色の四角は急降下で倒した所](docs/phase1-chunks.png)

絵は「台本で形と動きを組む → 背景透過の連番を描き出す → 1 枚のシートとコマの表(足元の点・印)にまとめる → Godot が起動時に読む」の流れです。2 倍の大きさで描き、画面では半分に縮めて出します(1 m = 1 マス = 40 px)。ロボは骨を使わず、体のつぶれ・伸びと車輪・アンテナ・目の動きにキーを打って作っています。当たりの形は絵からは作らず、balance.gd の箱です。

![Blender の台本で描いた丸いロボの 6 つの動き(上から 急降下・被弾・待機・跳ぶ・転がる・踏む)](docs/phase1-robot.png)

![柔らかい敵 blob の歩く動き](docs/phase1-blob.png)

![とげの敵 urchin のじっとしている動き(とげがゆっくり回る)](docs/phase1-urchin.png)

## ライセンス

MIT(LICENSE)。
