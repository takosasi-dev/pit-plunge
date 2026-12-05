# 調整値。数値はここだけに置く(INV-6)。§9.9 の初期値は作成者の目安で根拠は無い。Phase 1 で測って決め、§8.2 に書く。
# 「§9.9 に無い」と書いた値は Phase 1 の担当が足した物。長さは px、速さは px/秒、時間は tick(1/120 秒)。ui の演出は ms。写し元: knock-chain(242bcba)。
extends RefCounted

# --- 刻み(共通 §3)
const TICK_HZ := 120
const DT := 1.0 / TICK_HZ
const MAX_STEPS_PER_FRAME := 8

# --- 画面の割り付け(§9.4)
const TILE_PX := 40  # マス。1 m = 1 マス = 40 px(tools/art/render.py の PX_PER_M はこの 2 倍)
const SHAFT_X := 360.0  # 穴の左の壁の内側(§9.4)
const SHAFT_W := 560.0  # 穴の幅 = 14 マス
const VIEW_W := 1280.0
const VIEW_H := 720.0
const CHUNK_COLS := 14  # 区画 1 枚 = 14 × 18 マス(§9.5)
const CHUNK_ROWS := 18
const EPS := 0.001  # 当たりの箱の端を半開きにする幅(§9.9 に無い)

# --- ロボの動き(§9.9)
const G := 2000.0
const MAX_FALL := 900.0
const DIVE_SPEED := 1500.0
const MOVE_SPEED := 300.0
const AIR_ACCEL := 2200.0
const JUMP_V := 760.0  # 跳ぶ高さ 760^2 / (2*2000) = 約 144 px(3.6 マス)
const BOUNCE_V := 620.0  # 踏んで跳ねる高さ 約 96 px
const BOUNCE_HIGH_V := 860.0  # 踏む瞬間に踏むボタンを押していれば 約 185 px(FR-3)
const DIVE_MAX := 3  # INV-5
const PLAYER_HP := 4
const INVULN_TICKS := 90
# ロボの当たりの箱(§9.9 に無い)。直径 0.9 m = 36 px(Phase 0 の絵と同じ)。足元が箱の下の真ん中
const ROBOT_W := 36.0
const ROBOT_H := 36.0
# 被弾で弾かれる速さ(§9.9 に無い)。弾かないと、とげの敵の中に居続けて無敵が切れた所でまた当たる
const HURT_KNOCK_V := 420.0
const HURT_KNOCK_X := 180.0
const STOMP_ANIM_TICKS := 36  # 踏んだ絵を出す長さ(§9.9 に無い。絵だけに使う)
const HURT_ANIM_TICKS := 30  # 被弾の絵を出す長さ(同上)

# --- ヒットストップ(§9.9: 踏む 3・連鎖 5 ごと +1・上限 8)
const HITSTOP_STOMP := 3
const HITSTOP_COMBO_STEP := 5
const HITSTOP_MAX := 8
const HITSTOP_DIVE_KILL := 3  # 急降下で倒した時(§9.9 に無い)

# --- 敵(§9.9 に無い)。当たりの箱 [幅, 高さ](共通 §3: 当たりは絵から作らない)。敵の位置は箱の下の真ん中
const ENEMY_SIZE := {"blob": [36.0, 28.0], "urchin": [34.0, 34.0]}
const BLOB_SPEED := 40.0
const NEAR_PX := 900.0  # snapshot の enemies_near に入れる、ロボからの縦の距離

# --- カメラ(§9.9。ui だけが使う)
const CAMERA_TOP_RATIO := 0.3  # ロボを画面の上から 30% に置く(D-8)
# 落ちる速さ × これだけ下を多く見せる(上向きの速さは使わない)。§9.9 の 0.25 だと、落ちる速さの上限 900 でロボが画面の上の外(-9 px)、
# 急降下 1500 ではもっと外へ出たので 0.12 に下げ、さらにロボが画面の上から CAMERA_MIN_TOP より上へ行かないように止める
const CAMERA_LOOK_MUL := 0.12
const CAMERA_MIN_TOP := 72.0  # §9.9 に無い
const CAMERA_FOLLOW := 10.0  # なめらかに追う速さ(1/秒。§9.9 に無い)。踏んだ瞬間に先読みが数百 px 変わるため

# --- 画面の演出(§9.9 に無い。共通 §4。ui だけが使う。時間は ms)
const SHAKE_LEVELS := {"0": 0.0, "half": 0.5, "full": 1.0}  # 設定の画面は Phase 3。今は起動引数 --shake=0|half|full
const SHAKE_DIVE_KILL := 6.0
const SHAKE_HURT := 8.0
const SHAKE_BANK := 10.0  # 連鎖の確定(大きく出すのはここ 1 か所。FR-5)
const SHAKE_MS := 220
const FLASH_MS := 70  # 白く光る長さ(1 コマ強)
const DOWN_FADE_MS := 360  # 倒れた敵がつぶれて消えるまで
const BUMP_MS := 220  # 連鎖数の字が跳ねる長さ
const BUMP_SCALE := 0.5
const POPUP_MS := 1400  # 連鎖の確定の大きな表示
const BANK_BIG_MIN := 2  # この連鎖から大きく出す(1 連鎖の着地では出さない)
const RESTART_HOLD_MS := 500  # やり直しの長押し(§9.1)
const DOWN_WAIT_MS := 1200  # 体力 0 から区域の頭へ戻るまで(D-7)
const CLEAR_WAIT_MS := 2500  # 3 区画を抜けてから頭へ戻るまで(Phase 1 だけ。休み部屋は Phase 3)
const SFX_VOLUME_DB := -6.0
const SFX_VOICES := 8
const COMBO_PITCH_MAX := 12  # 連鎖で音程を上げる上限(半音。FR-5)

const SMOKE_TIMEOUT_SECONDS := 60.0  # --smoke の打ち切り

# 奥の背景(Phase 0 の試し。仮の値): 層ごとの流れる速さ(手前 = 1)と不透明度。順は奥から
const DEEP_PARALLAX := [0.3, 0.6]
# 不透明度は Phase 0 の 0.55 / 0.85 から下げた(壁と敵を重ねた合成の画像 docs/phase1-screens.png で、梁が足場に見え、壁が岩に紛れたため)
const DEEP_ALPHA := [0.35, 0.5]
