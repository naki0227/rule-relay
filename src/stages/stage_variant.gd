class_name StageVariant
extends RefCounted
## 入場時の名簿はホストが決定。途中参加・死亡・リセットでは配置を選び直さない。
## 空の名簿は広場・旧配置。人数が同じでもプレイヤーIDに欠番があるので、開始時の順も保存する。

enum Mode { CLASSIC, SOLO, MULTI }

const REVISION := 1

var seats: PackedInt32Array
## 旧配置を明示的に指定した比較プレイ。未移行面への自動フォールバックとは区別。
var classic: bool


func _init(players: PackedInt32Array = [], use_classic: bool = false) -> void:
	seats = players.duplicate()
	classic = use_classic


func mode() -> Mode:
	if seats.is_empty():
		return Mode.CLASSIC
	return Mode.SOLO if seats.size() == 1 else Mode.MULTI


func record_key() -> String:
	if seats.is_empty():
		return ""
	return ("solo:" if seats.size() == 1 else "multi:") + str(REVISION)


func identity(stage_id: String) -> Dictionary:
	return {
		"stage_id": stage_id, "revision": REVISION, "seats": seats.duplicate(), "classic": classic
	}


## 同じ人数でも別の面・別の版・別の席順のCPは使えない。
func matches(stage_id: String, data: Dictionary) -> bool:
	return (
		data.get("stage_id") == stage_id
		and data.get("revision") == REVISION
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
