# 文言。画面に出す文字はここだけに置く(INV-6)。
# 写し元: knock-chain の core/strings.gd(コミット 242bcba)。文言はこのゲームの物。
extends RefCounted

const TITLE := "PitPlunge"
const SUBTITLE := "落下踏みつなぎアクション(仮称)"
const NO_SHEET := "assets/sprites/%s.json を読めない"

const HUD_DEPTH := "深さ"
const HUD_DEPTH_VALUE := "%d m"
const HUD_HP := "体力"
const HUD_DIVES := "急降下"
const HUD_AREA := "区域 %d"
const HUD_COMBO := "連鎖"
const HUD_MAX_COMBO := "最大 %d"
const POPUP := "%d 連鎖!"
const DOWN := "体力が尽きた。区域の頭へ戻る"
const CLEARED := "ここまで(Phase 1 は区域 1 の最初の 3 区画)。頭へ戻る"
const AREA_ERROR := "区画を読めません"
