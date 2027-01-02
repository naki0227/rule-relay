class_name StageVariant
extends RefCounted
## 入場時の名簿はホストが決定。途中参加・死亡・リセットでは配置を選び直さない。
## 空の名簿は広場・旧配置。人数が同じでもプレイヤーIDに欠番があるので、開始時の順も保存する。

enum Mode { CLASSIC, SOLO, MULTI }

const REVISION := 2
const REWORK_REVISION := 3
## 立体迷路（StageMazes）に作り替えた配置。前の配置のCP・タイムと分ける。
const MAZE_REVISION := 4
## 形を組み替えた通常ステージだけ、旧コースとCP・タイムを分ける。
## 移っただけの面は同じ地形・入力である限りそのまま。
const REWORKED := [
	"relay_carry",
	"w1_lift_steps",
	"w1_push_path",
	"hill_top",
	"quarry",
	"bell_valley",
	"w2_echo_bells",
	"three_bells",
	"w2_rolling_shots",
	"w2_timed_bells",
	"windy_ridge",
	"floating_isles",
	"w3_cloud_corridor",
	"w4_creature_ladder",
	"creature_nest",
	"w4_weight_plates",
	"w4_herd_path",
	"w4_deep_forest",
	"ban_garden",
	"w5_sign_relay",
	"ruined_fort",
	"w6_warp_stones",
	"w6_peak_bells",
	"w7_summit_1",
	"w7_summit_4",
	"o2_2",
]

var seats: PackedInt32Array
## 旧配置を明示的に指定した比較プレイ。未移行面への自動フォールバックとは区別。
var classic: bool
var revision: int


func _init(
	players: PackedInt32Array = [], use_classic := false, layout_revision := REVISION
) -> void:
	revision = layout_revision
	seats = players.duplicate()
	classic = use_classic


func mode() -> Mode:
	if seats.is_empty():
		return Mode.CLASSIC
	return Mode.SOLO if seats.size() == 1 else Mode.MULTI


func record_key() -> String:
	if seats.is_empty():
		return ""
	return ("solo:" if seats.size() == 1 else "multi:") + str(revision)


func identity(stage_id: String) -> Dictionary:
	return {
		"stage_id": stage_id, "revision": revision, "seats": seats.duplicate(), "classic": classic
	}


## 同じ人数でも別の面・別の版・別の席順のCPは使えない。
func matches(stage_id: String, data: Dictionary) -> bool:
	return (
		data.get("stage_id") == stage_id
		and data.get("revision") == revision
		and data.get("classic", false) == classic
		and data.get("seats") is PackedInt32Array
		and (data["seats"] as PackedInt32Array) == seats
	)


static func valid_seats(players: PackedInt32Array) -> bool:
	if players.size() > StageDef.MAX_PLAYERS:
		return false
	for i in players.size():
		if (
			players[i] < RuleLedger.PLAYER_ID
			or players[i] > StageDef.MAX_PLAYERS
			or players.find(players[i]) != i
		):
			return false
	return true


## stage_idそのものは同じなので、初回報酬・開放・既存のクリアは失わない。
static func for_stage(
	stage_id: String, players: PackedInt32Array, use_classic := false
) -> StageVariant:
	var layout_version := REVISION
	if stage_id == "hub" or (not players.is_empty() and REWORKED.has(stage_id)):
		layout_version = REWORK_REVISION
	if not players.is_empty() and StageMazes.has_maze(stage_id, players.size() == 1):
		layout_version = MAZE_REVISION
	return StageVariant.new(players, use_classic, layout_version)
