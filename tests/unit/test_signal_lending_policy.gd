extends TestCase
## 台帳とステージ定義だけを確認する。シーン・プレイヤー操作・通信は動かさない。

const SINGLE := TriggerMode.Kind.SINGLE_SHOT
const REPEAT := TriggerMode.Kind.REPEAT
const SIGNAL := TriggerMode.Kind.SIGNAL
const JUMP := RuleAction.Kind.JUMP
const FORWARD := RuleAction.Kind.FORWARD
const BACK := RuleAction.Kind.BACK


func test_picker_cycle_and_old_selection_allow_only_player_modes() -> void:
	assert_eq(RadialSelector.MODES, [SINGLE, REPEAT])
	assert_false(InputMap.has_action(&"lend_range"))
	assert_eq(TriggerMode.player_selection(SIGNAL), SINGLE)
	assert_eq(TriggerMode.player_selection("2"), SINGLE)
	assert_eq(TriggerMode.player_selection(REPEAT), REPEAT)
	var world := GameWorld.new()
	world.cycle_mode()
	assert_eq(world.lend_mode, REPEAT)
	assert_false(world.set_lend_mode(SIGNAL))
	assert_eq(world.lend_mode, REPEAT, "invalid request does not alter the current choice")
	world.cycle_mode()
	assert_eq(world.lend_mode, SINGLE)
	world.free()


func test_live_coop_and_ledger_command_deny_signal_without_mutation() -> void:
	assert_true(WorldParty.allows_lend_choice({}))
	assert_true(WorldParty.allows_lend_choice({"mode": REPEAT}))
	assert_false(WorldParty.allows_lend_choice({"mode": SIGNAL}))
	assert_false(WorldParty.allows_lend_choice({"mode": str(REPEAT)}))
	var ledger := RuleLedger.new()
	ledger.register_player(2)
	ledger.register_entity(10, EntityKind.Kind.BLOCK)
	ledger.register_entity(11, EntityKind.Kind.BLOCK)
	var jump := ledger.give_player_item(JUMP, false, 0, 2)
	var targets := PackedInt32Array([10, 11])
	var disc := {"center": Vector3.ZERO, "radius": 1.0, "layer": 0}
	var saved := ledger.snapshot()
	var rejected := PartyCommand.apply(
		ledger, 2, PartyCommand.lend(jump.token_id, PackedInt32Array([10]), SIGNAL)
	)
	assert_eq(rejected["result"], PartyCommand.Result.REFUSED)
	assert_eq(rejected["detail"], RuleLedger.LendResult.MODE_NOT_SUPPORTED)
	assert_eq(
		ledger.snapshot(), saved, "rejected network request preserves both source and holders"
	)
	var rejected_range := PartyCommand.apply(
		ledger, 2, PartyCommand.lend(jump.token_id, targets, REPEAT, disc)
	)
	assert_eq(rejected_range["result"], PartyCommand.Result.REFUSED)
	assert_eq(rejected_range["detail"], RuleLedger.LendResult.RANGE_LENDING_REMOVED)
	assert_eq(ledger.snapshot(), saved, "range refusal changes no token or vessel")
	var granted := PartyCommand.apply(ledger, 2, PartyCommand.lend(jump.token_id, [10], REPEAT))
	assert_eq(granted["result"], PartyCommand.Result.OK)
	assert_eq(ledger.token(jump.token_id).holder_ids, PackedInt32Array([10]))


func test_authored_signal_tokens_survive_loadout_and_snapshot_and_cannot_be_taken() -> void:
	var world := StageCatalog.hub()
	_check_fixture(world, [1], "ow_bell_door", [FORWARD])
	for count: int in [1, 2, 3, 4]:
		var seats := PackedInt32Array([1, 2, 3, 4]).slice(0, count)
		var corridor := StageCatalog.by_id(
			"w3_cloud_corridor", StageCatalog.layout_for("w3_cloud_corridor", seats)
		)
		if count == 1:
			# ソロは立体迷路。水路の舟が、鐘の音で北へ進む
			_check_fixture(corridor, seats, "boat_a", [FORWARD])
			_check_fixture(corridor, seats, "boat_b", [FORWARD])
		else:
			_check_fixture(corridor, seats, "harbor_south", [FORWARD, BACK])
			_check_fixture(corridor, seats, "harbor_north", [BACK, FORWARD])
		var peak := StageCatalog.by_id(
			"w6_peak_bells", StageCatalog.layout_for("w6_peak_bells", seats)
		)
		_check_fixture(peak, seats, "echo_stone", [JUMP])


func _check_fixture(
	stage: StageDef, seats: PackedInt32Array, key: String, expected: Array[RuleAction.Kind]
) -> void:
	var ledger := RuleLedger.new()
	for id in seats:
		if id != RuleLedger.PLAYER_ID:
			ledger.register_player(id)
	var ids := StageLoadout.register_entities(ledger, stage)
	var entity := int(ids[key])
	StageLoadout.new(stage, ids).apply(ledger, seats)
	ledger.restore(ledger.snapshot())
	assert_eq(ledger.signal_actions(entity), expected, key)
	assert_true(ledger.recall_from_entity(entity).is_empty(), key + " fixed in restored ledger")
	for token in ledger.tokens_on(entity):
		assert_true(token.fixed, key)
