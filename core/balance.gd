# 調整値。数値はここだけに置く(INV-6)。初期値は仕様書 §9.9 の目安で根拠は無い。Phase 1 で測って決め、§8.2 に書く。
# Phase 0 では刻み・1 フレームの上限・画面の割り付け・奥の背景の流し方だけを使う。
# 写し元: knock-chain の core/balance.gd(コミット 242bcba)。
extends RefCounted

const TICK_HZ := 120
const MAX_STEPS_PER_FRAME := 8
const SMOKE_SECONDS := 1.0  # --smoke で画面を出してから終わるまで(§9.10)

const TILE_PX := 40  # マス。1 m = 1 マス = 40 px(tools/art/render.py の PX_PER_M はこの 2 倍)
const SHAFT_X := 360.0  # 穴の左の壁の内側(§9.4)
const SHAFT_W := 560.0  # 穴の幅 = 14 マス
const VIEW_H := 720.0
const CAMERA_TOP_RATIO := 0.3  # ロボを画面の上から 30% に置く(D-8・§9.9)。Phase 0 では確認画像のロボの位置だけに使う

# 奥の背景(Phase 0 の試し。仮の値): 層ごとの流れる速さ(手前 = 1)と不透明度。順は奥から
const DEEP_PARALLAX := [0.3, 0.6]
const DEEP_ALPHA := [0.55, 0.85]
const PHASE0_FALL_SPEED := 300.0  # Phase 0 の画面で穴を流す速さ(px/秒)。落ちる速さの目安ではない
