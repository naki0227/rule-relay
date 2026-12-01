extends TestCase
## ワールドごとの見た目（WorldTheme・WorldThemes。docs/world-variety-plan.md の 3）。


## 既定の見た目は 2026-12-01 までの全ワールド共通の値のまま（見た目を作っていないワールドは変わらない）。
func test_the_default_theme_keeps_the_old_look() -> void:
	var t := WorldTheme.default()
	assert_eq(t.sky_top, Color("#4a90e2"))
	assert_eq(t.sky_horizon, Color("#cde4f3"))
	assert_eq(t.fog_color, Color("#cfe3f0"))
	assert_almost(t.fog_density, 0.0045, 0.00001)
	var p := TerrainPalette.default()
	assert_eq(p.pick("grass", false), Color("#84bd5f"))
	assert_eq(p.pick("rock", true), Color("#c1b39c"))
	assert_eq(p.pick("base_deep", false), Color("#8c7863"))
	assert_eq(p.pick("no_such_kind", false), p.pick("rock", false), "unknown kinds use rock")


func test_every_stage_gets_a_theme_and_w1_w2_get_their_own() -> void:
	for def in StageCatalog.all_stages():
		var theme := WorldThemes.for_stage(def.stage_id)
		assert_true(theme != null, def.stage_id)
		var slot := CampaignPlan.slot(def.stage_id)
		var world_id := slot.world_id if slot != null else ""
		var expected := world_id if world_id in ["w1", "w2"] else "default"
		assert_eq(theme.id, expected, "%s (%s)" % [def.stage_id, world_id])
	assert_eq(
		WorldThemes.for_stage(StageCatalog.HUB_ID).id,
		"default",
		"the hub keeps the default for now"
	)


func test_w1_and_w2_look_different_from_each_other_and_the_default() -> void:
	var looks := [WorldTheme.default(), WorldThemes.for_world("w1"), WorldThemes.for_world("w2")]
	for i in looks.size():
		for j in range(i + 1, looks.size()):
			var a: WorldTheme = looks[i]
			var b: WorldTheme = looks[j]
			assert_ne(a.sky_top, b.sky_top, "%s vs %s: sky" % [a.id, b.id])
	var valley := WorldThemes.for_world("w2")
	assert_ne(valley.terrain.pick("grass", false), Color("#84bd5f"), "the valley has dry grass")


## 赤は禁止の札だけの色。景色（空・霧・粒・雲・地面）に禁止の赤に近い色を使わない。
func test_no_scenery_colour_is_close_to_the_ban_red() -> void:
	for id: String in ["default", "w1", "w2"]:
		var t := WorldThemes.for_world(id)
		var colours: Array[Color] = [t.sky_top, t.sky_horizon, t.sky_below, t.fog_color, t.ambient]
		colours.append_array(t.mote_tints)
		for pair: Array in t.terrain.colors.values():
			colours.append(pair[0])
			colours.append(pair[1])
		for c in colours:
			assert_false(_looks_like_the_ban(c), "%s: %s looks like the ban red" % [id, c])


## 禁止の赤（色相 9° の鮮やかな赤）に見えるか: 色相が ±11° 以内で、鮮やかで明るい。茶色の土や橙の空は当たらない。
func _looks_like_the_ban(c: Color) -> bool:
	var dh := absf(c.h - UiTheme.BAN.h)
	dh = minf(dh, 1.0 - dh)
	return dh < 0.03 and c.s > 0.45 and c.v > 0.5
