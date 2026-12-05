# Changelog

この形は [Keep a Changelog](https://keepachangelog.com/ja/1.1.0/) に従います。版は [Semantic Versioning](https://semver.org/lang/ja/) です。

## [0.1.0] - 2026-12-05

### 追加

- Phase 1 の芯: 左右に動く(空中でも効く)・地面から跳ぶ・落ちる速さの上限・敵を上から踏んで跳ねる(踏む瞬間に踏むボタンで高く)・連鎖(着地で確定、被弾で失う)・急降下(踏んで溜める、3 まで)・被弾と無敵・体力 0 で区域の頭へ戻る・R 長押しでやり直し
- 敵 2 種: blob(左右に歩く・踏める)、urchin(動かない・とげで踏めない・急降下で倒せる)。どちらも Blender の台本で描いた
- 区域 1 の最初の 3 区画(`data/chunks/1/`)と並べ方(`data/areas.json`)、区画の検査
- 画面: 真ん中の穴・左の帯(区域・深さ・体力・急降下)・右の帯(連鎖・最大・確定の大きな表示)・カメラ(下を先読み)
- 手応え: ヒットストップ(core)・画面の揺れと白い光(起動引数 `--shake=0|half|full`・`--no-flash`)・仮の効果音 8 つ(`tools/gen_sfx.py`)
- ロボの動きに 待機・急降下・被弾 を足した
- `--smoke` は記録(`data/replays/area1.json`)のとおり 3 区画を自動で遊ぶ。道具: draw_check・bench_step・chain_window・try_replay・chunk_map・screen_strip

### 変更

- 奥の背景の不透明度を 0.55 / 0.85 から 0.35 / 0.5 に下げた(壁と敵を重ねると、梁が足場に見え、壁が岩に紛れたため)

## [0.0.1] - 2026-12-04

### 追加

- Phase 0 の土台: Godot 4.7.2 のプロジェクト(1280×720、Compatibility、真ん中に幅 560 px の穴)、Windows の exe の書き出しと `--smoke`、自前のテストランナー
- Blender の台本で作った丸いロボ(転がる・跳ぶ・踏む。骨を使わない)と、描き出し(render.py)・シートにまとめる(pack.py)流れ
- 奥の背景の試し: 縦に繰り返す 2 層(岩壁と結晶・管と梁)を深さに応じて違う速さで流す画面と、その確認画像を作る道具
