class_name VariantKit
extends RefCounted
## 配置作成の共通部品。進行はstage_id、能力・移動は既存ランタイムをそのまま使う。


static func coop(stage: StageDef) -> bool:
	return stage.variant.mode() == StageVariant.Mode.MULTI


## 2人なら片方ずつ、3/4人なら1番・2番の脇へ増員。全員が同じ役を取れる。
static func banks(stage: StageDef, a: Vector3, b: Vector3, offset := Vector3.BACK) -> void:
	stage.spawn_points = [a, b, a + offset, b + offset]


static func moves(extra: Array[RuleAction.Kind] = []) -> Array[RuleAction.Kind]:
	var result: Array[RuleAction.Kind] = [
		RuleAction.Kind.FORWARD, RuleAction.Kind.LEFT, RuleAction.Kind.BACK, RuleAction.Kind.RIGHT
	]
	result.append_array(extra)
	return result


static func hint(stage: StageDef, at: Vector3, key: String, button: String, text: String) -> void:
	stage.hint_spots.append(StageDef.HintSpot.new(key, at, 2.8, button, text))


static func plate(
	stage: StageDef, key: String, cell: Vector3i, weight := 1, size := Vector2i.ONE
) -> MechanismSpecs.PlateSpec:
	var p := MechanismSpecs.PlateSpec.new(key, cell)
	p.required_weight = weight
	p.size = size
	stage.mechanisms.plates.append(p)
	return p


static func launcher(
	stage: StageDef, key: String, cell: Vector3i, direction: Vector3i
) -> StageDef.BlockSpec:
	var block := StageDef.BlockSpec.new(key, cell)
	block.launcher_direction = direction
	stage.blocks.append(block)
	return block


static func latched_bridge(
	stage: StageDef, key: String, at: Vector2i, span: Vector2i, y: int, sources: PackedStringArray
) -> MechanismSpecs.DoorSpec:
	var bridge := CampaignKit.bridge(stage, key, at, span, y, sources)
	bridge.mode = MechanismSpecs.DoorMode.LATCH
	return bridge


## 装備の原本は常設、人数差だけをhelpersへ。再入場・全員リセット以外では増やさない。
static func copies(
	stage: StageDef, action: RuleAction.Kind, base: Vector3, step: Vector3, include_first := true
) -> void:
	var part := StageLoadout.equipment_part(action)
	var title := StageLoadout.equipment_name(action)
	if include_first:
		CampaignKit.item(stage, action, base, part, title)
	for count in range(2, StageDef.MAX_PLAYERS + 1):
		if not stage.helpers.has(count):
			stage.helpers[count] = []
		for i in range(1, count):
			var item := StageDef.PlacementSpec.in_world(action, base + step * i)
			item.part = part
			item.item_name = title
			stage.helpers[count].append(item)


## クリア表示と判定を同じ定義で更新。どの物体を重しにするかは指定しない。
static func support(stage: StageDef, keys: PackedStringArray, label: String) -> void:
	require_result(stage, ClearCondition.supported(keys, label))


static func require_result(stage: StageDef, need: ClearCondition) -> void:
	if stage.clear_condition.kind == ClearCondition.Kind.ALL_OF:
		stage.clear_condition.parts.append(need)
	else:
		stage.clear_condition = ClearCondition.all_of([stage.clear_condition, need])


static func all_bells(stage: StageDef) -> PackedStringArray:
	var keys := PackedStringArray()
	for bell in stage.bells:
		keys.append(bell.key)
	return keys
