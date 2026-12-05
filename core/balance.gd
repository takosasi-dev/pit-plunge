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
const SPIKE_GAP := 3  # 壊せる床の真下この数のマスに、とげの床を置かない(§10。区画の検査)
# 通れるかの検査(core/walk.gd)で、落ちながら横へ 1 マス寄るのに要る行の数。落ちる速さの上限 900 と左右 300 で、1 マス寄る間に約 3 マス落ちる
const WALK_DRIFT_ROWS := 3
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
const ENEMY_SIZE := {"blob": [36.0, 28.0], "urchin": [34.0, 34.0], "bat": [32.0, 24.0], "shell": [36.0, 26.0],
	"jelly": [40.0, 30.0], "turret": [34.0, 34.0]}
const WALK_SPEED := {"blob": 40.0, "shell": 30.0}  # 歩く敵の速さ
# 宙の敵の揺れ [横の振れ幅 px, 縦の振れ幅 px, 1 周の tick]。横 x・縦 2 倍の速さの 8 の字。位置は区画の検査が見る(壁に当たらない)
const FLOAT := {"bat": [36.0, 10.0, 300], "jelly": [0.0, 8.0, 240]}
const FLOAT_PHASE_STEP := 1.7  # 敵の番号ごとに揺れの位相をずらす(ラジアン。乱数を使わない)
const HITSTOP_JELLY := 2  # jelly で跳ねた時(連鎖に数えないので踏むより短く)
# turret: ロボが縦にこの距離の中に居る間だけ数え、TURRET_PERIOD tick ごとに横へ撃つ。撃つ前の TURRET_TELEGRAPH tick は予兆(光る)
const TURRET_WAKE_PX := 480.0
const TURRET_PERIOD := 150
const TURRET_TELEGRAPH := 45
const TELEGRAPH_MIN := 30  # どの攻撃も、この tick より短い予兆で撃たない(テストが見る)
const SHOT_SPEED := 260.0
const SHOT_SIZE := 12.0
const NEAR_PX := 900.0  # snapshot の enemies_near に入れる、ロボからの縦の距離

# --- 宝石(§9.9 に無い)。倒した敵の真ん中に出て宙に止まる。出てから GEM_PICK_DELAY tick は拾えない(踏んだ瞬間に拾わない)
# 連鎖の途中で拾うと保留になり、着地で 保留 × 連鎖数 が入る(D-2。倍率 = 連鎖数)。連鎖が無い時に拾うとそのまま入る
const GEM_VALUE := {"blob": 1, "bat": 1, "shell": 2, "urchin": 2, "turret": 3}
const GEM_SIZE := 20.0
const GEM_PICK_DELAY := 30

# --- カメラ(§9.9。ui だけが使う)
const CAMERA_TOP_RATIO := 0.3  # ロボを画面の上から 30% に置く(D-8)
# 落ちる速さ × これだけ下を多く見せる(上向きの速さは使わない)。§9.9 の 0.25 だと、落ちる速さの上限 900 でロボが画面の上の外(-9 px)、
# 急降下 1500 ではもっと外へ出たので 0.12 に下げ、さらにロボが画面の上から CAMERA_MIN_TOP より上へ行かないように止める
const CAMERA_LOOK_MUL := 0.12
const CAMERA_MIN_TOP := 72.0  # §9.9 に無い
const CAMERA_FOLLOW := 10.0  # なめらかに追う速さ(1/秒。§9.9 に無い)。踏んだ瞬間に先読みが数百 px 変わるため

# --- 画面の演出(§9.9 に無い。共通 §4。ui だけが使う。時間は ms)
const SHAKE_LEVELS := {"0": 0.0, "half": 0.5, "full": 1.0}  # 設定の画面で選ぶ(なし・半分・普通)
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
const REST_WAIT_MS := 700  # 区域を抜けてから休み部屋の画面を出すまで(抜けた所を少し見せる)
const SFX_VOLUME_DB := -6.0
const SFX_VOICES := 8
const COMBO_PITCH_MAX := 12  # 連鎖で音程を上げる上限(半音。FR-5)

const SMOKE_TIMEOUT_SECONDS := 60.0  # --smoke の打ち切り

# 奥の背景(Phase 0 の試し。仮の値): 層ごとの流れる速さ(手前 = 1)と不透明度。順は奥から
const DEEP_PARALLAX := [0.3, 0.6]
# 不透明度は Phase 0 の 0.55 / 0.85 から下げた(壁と敵を重ねた合成の画像 docs/phase1-screens.png で、梁が足場に見え、壁が岩に紛れたため)
const DEEP_ALPHA := [0.35, 0.5]

# --- 保存と画面(Phase 3。§9.9 に無い)
const DAILY_KEEP_DAYS := 60  # 今日の潜りの記録を残す日の数(§9.8 の直近 60 日)
const DEFAULT_SFX := 0.8  # 効果音の音量の初め(0〜1)
const SFX_STEP := 0.1  # 設定の画面で 1 回に変える音量
const MENU_GUARD_MS := 400  # 休み部屋・結果の画面は、出てからこの間の決定を受けない(踏むボタンの連打で飛ばない)
const SMOKE_MENU_FRAMES := 3  # --smoke で、画面が出てから入力を送るまでのフレーム
