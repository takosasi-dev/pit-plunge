# 文言。画面に出す文字はここだけに置く(INV-6。区画の検査の理由だけは chunk_store.gd・shaft.gd にある)。
# 字体は strings.gd ほかの文字列の字だけに絞っている: 変えたら python tools/subset_font.py を回し直す(tests/test_font.gd が見る)。
# 写し元: knock-chain の core/strings.gd(コミット 242bcba)。文言はこのゲームの物。
extends RefCounted

const TITLE := "PitPlunge"
const SUBTITLE := "落下踏みつなぎアクション(仮称)"
const NO_SHEET := "assets/sprites/%s.json を読めない"

# --- 潜りの画面(左右の帯)
const HUD_DEPTH := "深さ"
const HUD_DEPTH_VALUE := "%d m"
const HUD_HP := "体力"
const HUD_DIVES := "急降下"
const HUD_AREA := "区域 %d"
const HUD_COMBO := "連鎖"
const HUD_MAX_COMBO := "最大 %d"
const HUD_TIME := "時間"
const HUD_MODE := {"normal": "いつもの潜り", "daily": "今日の潜り"}
const HUD_SEED := "種 %d"
const POPUP := "%d 連鎖!"
const DOWN := "体力が尽きた。区域の頭へ戻る"
const HUD_GEMS := "宝石"
const HUD_GEMS_PENDING := "+%d × %d"
const AREA_ERROR := "区画を読めません"

# --- タイトル(FR-13・FR-15)
const TITLE_NORMAL := "いつもの潜り"
const TITLE_DAILY := "今日の潜り"
const TITLE_SETTINGS := "設定"
const TITLE_QUIT := "おわる"
const REC_NORMAL := "いつもの潜り  最速 %s ・ 最大連鎖 %d"
const REC_NORMAL_NONE := "いつもの潜り  まだ底に着いていない"
const REC_DAILY := "今日の潜り(%s)  時間 %s ・ 宝石 %d ・ 連鎖 %d"
const REC_DAILY_NONE := "今日の潜り(%s)  まだ潜っていない"
const SAVE_BROKEN := "保存を読めなかったので、新しく始めた(古い物は save.broken.json に残した)"
const MENU_HINT := "上下で選ぶ ・ 決定 Enter / Space / J / A ・ 戻る Esc / B"
const TIME_FMT := "%d:%04.1f"  # 分:秒

# --- 休み部屋(FR-11)
const REST_TITLE := "休み部屋"
const REST_CLEARED := "区域 %d を抜けた"
const REST_STATS := "宝石 %d ・ 最大連鎖 %d ・ 倒した数 %d ・ 時間 %s"
const REST_HEAL := "体力が全快した"
const REST_NEXT := "先へ潜る"
const REST_LAST := "この先が底(区域 2〜4 はまだ無い)"

# --- 結果(FR-12・FR-14)
const RESULT_TITLE := "底に着いた"
const RESULT_MODE := "%s ・ 種 %d"
const RESULT_TIME := "時間 %s"
const RESULT_STATS := "宝石 %d ・ 最大連鎖 %d ・ 倒した数 %d"
const RESULT_NEW_TIME := "最速の新記録!"
const RESULT_NEW_COMBO := "最大連鎖の新記録!"
const RESULT_COPY := "種をコピー"
const RESULT_COPIED := "種 %d をコピーした"
const RESULT_TITLE_BACK := "タイトルへ"

# --- 一時停止(FR-17)
const PAUSE := "一時停止"
const PAUSE_WHY := {"key": "", "focus": "窓のフォーカスが外れたので止めた", "pad": "ゲームパッドが抜けたので止めた"}
const PAUSE_RESUME := "つづける"
const PAUSE_RESTART := "区域の頭から"
const PAUSE_SETTINGS := "設定"
const PAUSE_QUIT := "タイトルへ(この潜りは記録しない)"

# --- 設定(FR-18・FR-19)
const SETTINGS := "設定"
const SET_SFX := "効果音  %d%%"
const SET_SHAKE := "画面の揺れ  %s"
const SET_FLASH := "白い光  %s"
const SET_KEYS := "キーの割り当て"
const SHAKE_NAMES := {"0": "なし", "half": "半分", "full": "普通"}
const FLASH_NAMES := ["なし", "あり"]
const SETTINGS_HINT := "決定で次の値 ・ 左右で変える ・ すぐ効いて保存される"
const BACK := "戻る"
const KEYS_TITLE := "キーの割り当て"
const KEYS_GUIDE := "選んで決定 → 新しいキーを押す(Esc でやめる)。ゲームパッドは変わらない"
const KEYS_ROW := "%s  :  %s"
const KEYS_WAIT := "キーを押す…"
const KEYS_RESET := "初めに戻す"
const ACTION_NAMES := {"move_left": "左へ", "move_right": "右へ", "down": "下(急降下)", "jump": "跳ぶ", "stomp": "踏む",
	"restart": "区域の頭へ(長押し)", "pause": "一時停止"}
