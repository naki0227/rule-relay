class_name BellBeam
extends Node3D
## 鳴らすことが目的の鐘の光の柱（2026-11-30 本人の判断。報告書 F14: 2-3 では 3 つの鐘のうち出現地点から見えるのが
## 北の鐘だけで、残りを探していた）。目的の鐘がある全部のステージで、同じ見た目にする。
## - 巣の柱（WishMarker）と同じ柔らかい柱で、色は青緑（巣の色・夕日・赤とは別。夕日と赤は選択と巣で使う）
## - 鐘の上の文字より上から立てる（鐘と文字を隠さない）。カメラが近いと薄くなって消え、近く〜中くらいのきょりでは
##   画面の真ん中と上の帯で薄くする（巣の柱と同じ。画面をごちゃごちゃにしない）。カメラが柱の中なら描かない
## - 鐘が鳴ったら消える（クリアの記録 StageWorld.activated。チェックポイントへ戻って鳴っていないことになれば戻る）。
##   参加者の画面では activated が届かないので、鐘が鳴っているのを一度見たら消す

const TINT := Color("#5fbfb0")
const ALPHA: float = 0.55
const COLUMN_HEIGHT: float = 16.0
## 鐘の足もとから柱の下の端まで（鐘の上の文字「鐘（F で鳴らす）」より上）。
const BASE: float = 2.4
const BOTTOM_RADIUS: float = 0.4
const TOP_RADIUS: float = 0.2
const FADE_NEAR: float = 4.0
const FADE_FAR: float = 12.0

var bell: Bell
var key: String = ""
var stage: StageWorld
var column: LightColumn
var _heard: bool = false
var _choices := PackedStringArray()


static func attach(p_stage: StageWorld, p_bell: Bell, p_key: String) -> BellBeam:
	var beam := BellBeam.new()
	beam.name = "BellBeam_%s" % p_key
	beam.stage = p_stage
	beam.bell = p_bell
	beam.key = p_key
	beam._choices = p_stage.def.clear_condition.shared_bells(p_key)
	if beam._choices.is_empty():
		beam._choices.append(p_key)
	p_stage.add_child(beam)
	beam.global_position = p_bell.global_position
	return beam


func _ready() -> void:
	column = LightColumn.make(
		"Column",
		Color(TINT, ALPHA),
		BOTTOM_RADIUS,
		TOP_RADIUS,
		COLUMN_HEIGHT,
		FADE_NEAR,
		FADE_FAR,
		1.0
	)
	column.position.y = BASE + COLUMN_HEIGHT * 0.5
	add_child(column)


## 鐘が鳴った（目的を果たした）か。
func is_rung() -> bool:
	if stage != null:
		for source in _choices:
			if stage.activated.has(source):
				return true
	return _heard


func _process(_delta: float) -> void:
	if stage != null and stage.replica and not _heard:
		for source in _choices:
			var candidate := stage.bells_by_key.get(source) as Bell
			if is_instance_valid(candidate) and candidate.is_ringing():
				_heard = true
				break
	column.shown = not is_rung()
