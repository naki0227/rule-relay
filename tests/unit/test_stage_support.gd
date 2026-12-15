extends TestCase
## 踏み逃げ、通過中、回収後、別の支え。手順や箱の名前では判定しない。


func test_the_weight_must_still_be_there_but_either_plate_can_be_used() -> void:
	var keys := PackedStringArray(["west", "knoll"])
	var need := ClearCondition.supported(keys, "重み")
	keys.clear()
	assert_false(need.is_met({"activated": PackedStringArray(["west"])}))
	assert_false(need.is_met({"supported": PackedStringArray(["other"])}))
	assert_true(need.is_met({"supported": PackedStringArray(["west"])}))
	assert_true(need.is_met({"supported": PackedStringArray(["knoll"])}))
	assert_false(need.is_met({"supported": PackedStringArray()}))
	var errors := PackedStringArray()
	need.validate_sources(PackedStringArray(["west"]), PackedStringArray(["knoll"]), errors)
	assert_eq(errors.size(), 1)


func test_a_different_bell_is_valid_but_a_plate_cannot_fake_a_bell() -> void:
	var need := ClearCondition.one_bell(["upper", "lower"], "鐘")
	assert_false(need.is_met({"supported": PackedStringArray(["upper"])}))
	for key: String in ["upper", "lower"]:
		assert_true(need.is_met({"activated": PackedStringArray([key])}))
	var errors := PackedStringArray()
	need.validate_sources(PackedStringArray(), PackedStringArray(["upper", "lower"]), errors)
	assert_true(errors.is_empty())


func test_crossing_the_nest_in_mid_air_is_not_a_landing() -> void:
	var box := AABB(Vector3.ZERO, Vector3.ONE)
	var need := ClearCondition.carry_object("kit", box)
	var snap := {"entities": {"kit": box.get_center()}, "resting": PackedStringArray(["bunny"])}
	assert_false(need.is_met(snap))
	snap.resting = PackedStringArray(["kit"])
	assert_true(need.is_met(snap))
	snap.entities = {"kit": Vector3(2, 0, 0)}
	assert_false(need.is_met(snap))
