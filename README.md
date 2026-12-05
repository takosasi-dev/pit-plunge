# PitPlunge(仮称)

> **開発の状況: Phase 3(区域 1 の候補の区画・休み部屋・画面一式・保存・今日の潜り)。名前は仮称。**
> タイトルから「いつもの潜り」か「今日の潜り」を選び、区域 1(決まった最初の 3 区画と、候補 18 枚から種で選んだ 9 区画、合わせて 12 区画)を落ちます。抜けると休み部屋、その先が底(結果)です。
> 区域 2〜4 は Phase 4 なので、今は区域 1 の休み部屋の先が底です。敵 4 種・足場・壊せる床・とげの床・宝石・弾は形だけの絵です(作り込みは Phase 5)。BGM はまだありません。

深い縦穴を落ちながら敵を踏んで跳ね、着地せずに踏み続けて連鎖を伸ばすアクションゲーム。画面は横長のまま、真ん中の穴を縦に落ちていきます。Windows 用。絵は Blender の台本で作ります。

![区域 1 の 3 区画を、記録した入力で通した時の穴の中を 6 枚並べた合成の画像(奥の背景・壁・敵・ロボ。字と演出は入れていない)。実際の画面ではなく Image の合成](docs/phase1-screens.png)

## 画面

| 画面 | 中身 | ボタン |
|---|---|---|
| タイトル | 題名・いつもの潜りの最速と最大連鎖・今日の潜りのその日の記録 | いつもの潜り(毎回違う種)・今日の潜り(日付の種。同じ日なら誰でも同じ穴)・設定・おわる |
| 潜り | 真ん中の穴。左の帯に区域・深さ・体力・急降下・時間、右の帯に連鎖・最大・宝石 | Esc / Start で一時停止 |
| 休み部屋 | 区域を抜けた所。ここまでの宝石・最大連鎖・倒した数・時間。体力が全快する | 先へ潜る |
| 結果 | 底に着いた時の時間・宝石・最大連鎖・倒した数・種、新記録 | 種をコピー(種の数をクリップボードへ)・タイトルへ |
| 一時停止 | 窓のフォーカスが外れた・ゲームパッドが抜けた時も自動で止まる | つづける・区域の頭から・設定・タイトルへ(この潜りは記録しない) |
| 設定 | 効果音の音量(10% 刻み)・画面の揺れ(なし・半分・普通)・白い光(あり・なし)。すぐ効いて保存される | キーの割り当て(キーボードだけ。ゲームパッドは変わらない)・戻る |

画面の操作: 上下(矢印・W / S・十字キー・左スティック)で選び、決定は Enter / Space / J / パッドの A、戻るは Esc / パッドの B。設定の値は左右でも変わります。休み部屋と結果は、出てすぐ(0.4 秒)の決定を受けません(踏むボタンの連打で飛ばないように)。

保存: `%APPDATA%\Godot\app_userdata\PitPlunge\save.json`(いつもの潜りの最速と最大連鎖・今日の潜りの日ごとの記録 直近 60 日・設定・キー)。読めない時は `save.broken.json` に退避して新しく始め、タイトルに 1 行出します。記録は底に着いた潜りだけです。

## 操作

| 動作 | キーボード | ゲームパッド |
|---|---|---|
| 左右に動く(空中でも効く) | A / D | 左スティック・十字キー |
| 跳ぶ(地面から) | Space | A |
| 踏むボタン(踏む瞬間に押していれば高く跳ねる) | J | X |
| 急降下(空中で、下を押しながら踏むボタン) | S + J | 下 + X |
| 区域の頭からやり直す | R を長押し | Back を長押し |
| 一時停止 | Esc | Start |

- 敵を上から踏むと倒れて跳ね返り、連鎖が 1 増え、急降下が 1 溜まります(3 まで。左の帯の黄色の三角)。
- 着地すると連鎖が確定します(2 連鎖以上で右の帯に大きく出ます)。被弾すると連鎖は確定せずに消えます。
- 赤いとげの敵(urchin)は踏めません。急降下中は触れた敵を全部倒します。急降下は着地で終わり、壊せる床を割って進みます。
- 倒した敵は宝石を落とします(少し待つと拾えます)。連鎖の途中で拾った宝石は保留になり、着地で「保留 × 連鎖数」が入ります(右の帯)。被弾すると保留は消えます。
- 最初の区画だけは、敵に横から触れても痛くありません。体力(左の帯の赤い丸)が 0 になると区域の頭へ戻ります(割った床・敵・宝石も戻ります)。区域を抜けると体力は全快します。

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

## 動かすのに要る物

| 物 | 版 |
|---|---|
| Godot | 4.7.2(Windows の書き出しテンプレートも) |
| Blender | 4.2 LTS(絵を作り直す時だけ) |
| Python | 3.11 以上と Pillow(絵をシートにまとめる時だけ)・fontTools(字体を絞り直す時だけ。効果音の合成は標準ライブラリだけ) |

Godot と Blender の場所は環境変数 `GODOT`・`BLENDER` で渡します(無ければ PATH の `godot`・`blender`)。どのコマンドも窓を出しません。

```
python tools/gd.py import     # 最初に 1 回(取り込み)
python tools/gd.py test       # テスト
python tools/gd.py export     # build/PitPlunge.exe を作る
python tools/gd.py smoke      # 書き出した exe を窓なしで起動し、タイトル → 設定 → いつもの潜り(区域 1 の 12 区画を記録 smoke_area1 で自動で遊ぶ。途中で一時停止) → 休み部屋 → 結果 → タイトル と通して保存を読み直し、区画ごとの記録 9 本も流して SMOKE_OK を見る
python tools/gd.py devsmoke   # 書き出さずに同じ smoke
python tools/gd.py art        # Blender で描き出し(art_out/)、シートにまとめる(assets/sprites/)
python tools/gen_sfx.py       # 仮の効果音を合成する(assets/sfx/)
python tools/gd.py run res://tools/api_probe.gd        # 使う Godot の API 名がこの版にあるか
python tools/gd.py run res://tools/draw_check.gd       # 潜りの画面の描く関数を被弾・確定・体力 0 などの場面で回し、画面 6 つも出す
python tools/gd.py run res://tools/run_bot.gd --seeds 1-10   # 種で組んだ区域 1 を、自動で探した入力で通せるか(--write で種 42 の記録 smoke_area1 を書く)
python tools/subset_font.py   # 画面の字体を画面に出る字だけに絞り直す(文言を変えたら。fontTools が要る)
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
  day_index.gd   日付 → 今日の潜りの種
  balance.gd・strings.gd・rng.gd
data/        区画(chunks/1/*.json)・区域の並べ方(areas.json)・入力の記録(replays/*.json。smoke とテストが流す)
save/        保存(save_store.gd)
ui/          画面の切り替え(main.gd)・潜り(dive_view.gd)・タイトル・休み部屋・結果・設定・キー・一時停止(title・rest_room・result・settings・keys・pause.gd)・形だけの絵(shapes.gd)・演出(fx.gd)・カメラ(camera.gd)・奥の背景(deep_view.gd)・シート(sprites.gd・actor.gd)
audio/       効果音の再生(sfx.gd)
art_src/     Blender の台本(robot.py・blob.py・urchin.py・deep_far.py・deep_mid.py)と色の表(palette.py)
tools/art/   render.py(Blender で描き出す)・pack.py(シートと表にまとめる)
tests/       自前のテストランナー(python tools/gd.py test)と walk_all.gd
```

区画 1 枚は 14 × 18 マス(1 マス 40 px、1 画面ぶん)。`#` が壁、`.` が空、`-` が足場、`x` が壊せる床、`*` がとげの床です。区域 1 の最初の 3 枚は決まった物を出します(1: 柔らかい敵を上から踏む、2: 踏み続けて連鎖を伸ばす、3: とげの敵は急降下で倒す)。残り 9 枚は `data/areas.json` の候補 18 枚から種で重ならないように選びます(同じ種なら同じ穴)。どの区画も「入る時に急降下 0 で、区画の中で踏んで溜めた分だけ使って、上の口のどの列からでも下の口へ抜けられる」ことを検査しています。

![種 42 の区域 1 の 12 区画の地図(左から上 → 下の順。区画 1〜3 は固定、4〜12 は候補から種で選んだ物)。白の点は --smoke の記録(tools/run_bot.gd が自動で探した入力)で通ったロボの道すじ、黄色は急降下中。色の箱は敵(緑 blob・紫 bat・赤 urchin・青 shell・桃 jelly・灰 turret)](docs/phase3-area1.png)

Phase 3 で足した候補の区画 12 枚: zigzag(左右の棚を交互に)・bat_ladder(bat の縦の列で連鎖)・funnel(すぼまる漏斗)・break_twin(壊せる床 2 段)・platforms(足場と歩く敵)・shell_pit(shell の棚)・jelly_lift(jelly とすみのとげの床)・turret_gap(左右の砲台と足場)・urchin_field(宙のとげの敵をよけて落ちる)・mixed(敵の混ぜ合わせ)・spike_shelf(とげの棚をよける)・drop(長い落下ととげの敵)。

![Phase 2 の候補の区画 6 枚の地図(左から bats・shells・jelly・turret・break・spikes)。灰色が壁、黄土の線が足場、茶色が壊せる床(暗い所は記録で割った所)、桃色がとげの床、色の箱が敵。白の点が記録で通ったロボの道すじ、黄色は急降下中。緑は踏んだ所、黄は急降下で倒した所、水色は jelly で跳ねた所、赤は被弾](docs/phase2-chunks.png)

![区域 1 の 3 区画の地図(左から 1・2・3)。灰色が壁、緑が blob、赤が urchin。白の点が記録で通ったロボの道すじ、黄色の点は急降下中。緑の四角は踏んだ所、黄色の四角は急降下で倒した所](docs/phase1-chunks.png)

絵は「台本で形と動きを組む → 背景透過の連番を描き出す → 1 枚のシートとコマの表(足元の点・印)にまとめる → Godot が起動時に読む」の流れです。2 倍の大きさで描き、画面では半分に縮めて出します(1 m = 1 マス = 40 px)。ロボは骨を使わず、体のつぶれ・伸びと車輪・アンテナ・目の動きにキーを打って作っています。当たりの形は絵からは作らず、balance.gd の箱です。

![Blender の台本で描いた丸いロボの 6 つの動き(上から 急降下・被弾・待機・跳ぶ・転がる・踏む)](docs/phase1-robot.png)

![柔らかい敵 blob の歩く動き](docs/phase1-blob.png)

![とげの敵 urchin のじっとしている動き(とげがゆっくり回る)](docs/phase1-urchin.png)

## ライセンス

MIT(LICENSE)。同梱の字体 Noto Sans JP は SIL Open Font License 1.1 です([THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md))。
