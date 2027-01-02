extends TestCase
## ワールドごとの見た目の値（Biome・BiomeStyle・BiomeDecor。docs/adr/0026）: 11 のバイオームが作り込まれていて、
## 大きな面に鮮やかな赤・だいだいを使わず、ルールの色（禁止・選択の夕日・はちみつ・鐘の光の柱）が地面と空の上で
## 見分けられ、ワールドどうしがはっきり違うこと。

## ルールの色（src/ui/ui_theme.gd・src/game/bell_beam.gd）
const RULE_COLORS := {
	"ban": Color("#e0644f"),
	"selection": Color("#f09a45"),
	"honey": Color("#e2a72e"),
	"bell": Color("#5fbfb0"),
}
## ルールの色と大きな面の色の最小の差（RGB の距離）
const RULE_GAP := 0.2
## 2 つのワールドの見た目の差の最小（上面・崖・空・霧の色の差の合計）
const WORLD_GAP := 0.35


func _ids() -> Array:
	return Biome.Id.values()


## 大きな面の色（上面・崖・空・霧・島の下）。暗い茶（明るさ 0.7 以下）は禁止・選択の色に見えないので数えない。
static func _large_areas(s: BiomeStyle) -> Array[Color]:
	var result: Array[Color] = [
		s.top_dark,
		s.top_light,
		s.soil,
		s.rock,
		s.sky_top,
		s.sky_horizon,
		s.fog_color,
		s.below_color
	]
	result.append_array(s.strata)
	return result


static func _distance(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()


func test_every_biome_is_finished() -> void:
	for id: int in _ids():
		var s := Biome.style(id)
		assert_false(s.provisional, "%s is styled" % Biome.Id.keys()[id])
		assert_eq(s.id, id)
		assert_true(BiomeDecor.SETS.has(id), "%s has a decor set" % Biome.Id.keys()[id])
		assert_false(BiomeDecor.solid_models(id).is_empty())
		assert_false(BiomeDecor.clutter_models(id).is_empty())
		assert_false(BiomeDecor.far_models(id).is_empty())
	for world_id: String in Biome.WORLDS:
		assert_eq(Biome.style(Biome.for_world(world_id)).id, Biome.WORLDS[world_id])


func test_no_large_area_is_saturated_red_or_orange() -> void:
	for id: int in _ids():
		var s := Biome.style(id)
		for c in _large_areas(s):
			var hue := c.h * 360.0
			var reddish := hue <= 45.0 or hue >= 345.0
			assert_false(
				reddish and c.s > 0.5 and c.v > 0.7,
				"%s uses %s (hue %d, sat %.2f)" % [Biome.Id.keys()[id], c.to_html(false), hue, c.s]
			)
	for c in BiomeScenery.RAINBOW:
		assert_lt(c.s, 0.3, "the rainbow stays pastel: %s" % c.to_html(false))


func test_rule_colors_stand_out_on_every_ground_and_sky() -> void:
	for id: int in _ids():
		var s := Biome.style(id)
		for area: Color in [s.top_dark, s.top_light, s.sky_top, s.sky_horizon]:
			for rule: String in RULE_COLORS:
				assert_gt(
					_distance(area, RULE_COLORS[rule]),
					RULE_GAP,
					"%s: %s on %s" % [Biome.Id.keys()[id], rule, area.to_html(false)]
				)


func test_fixed_rock_is_clearly_darker_than_rock() -> void:
	for id: int in _ids():
		var s := Biome.style(id)
		assert_lt(s.fixed_rock.get_luminance(), s.rock.get_luminance() - 0.1, Biome.Id.keys()[id])


func test_every_two_worlds_look_different() -> void:
	var ids := _ids()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var a := Biome.style(ids[i])
			var b := Biome.style(ids[j])
			var gap := (
				_distance(a.top_color(0.5), b.top_color(0.5))
				+ _distance(a.strata_color(0.0), b.strata_color(0.0))
				+ _distance(a.sky_top, b.sky_top)
				+ _distance(a.fog_color, b.fog_color)
			)
			if a.below != b.below or a.scenery != b.scenery:
				gap += WORLD_GAP
			assert_gt(
				gap, WORLD_GAP, "%s vs %s" % [Biome.Id.keys()[ids[i]], Biome.Id.keys()[ids[j]]]
			)


func test_every_solid_decor_has_a_collision_shape_and_clutter_has_none() -> void:
	for id: int in _ids():
		for model: String in BiomeDecor.solid_models(id):
			assert_true(HubProps.is_solid(model), "%s has collision" % model)
		for model: String in BiomeDecor.clutter_models(id):
			assert_true(HubProps.is_clutter(model), "%s is ground clutter" % model)


## W6・W8 のステージの中と広場の地方の値（SummitStyles）: 大きな面の色とルールの色の決まりは同じ。
## 7-1 とほかの世界の値は変えず、W6・W7・W8 のステージの中は互いにはっきり違う。
func test_the_ice_peak_and_the_sky_palace_dress_only_their_own_stages() -> void:
	var peak := Biome.style_for_stage("w6_warp_stones")
	var palace := Biome.style_for_stage("w7_summit_6")
	assert_eq(peak.decor_set, SummitStyles.PEAK)
	assert_eq(palace.decor_set, SummitStyles.PALACE)
	assert_eq(Biome.style(Biome.Id.SNOW).decor_set, &"snow", "the plain snow stays")
	assert_eq(Biome.style_for_hub_world("w6").rock, peak.rock, "the plaza matches the stages")
	assert_eq(Biome.style_for_hub_world("w8").rock, palace.rock)
	assert_ne(Biome.style_for_stage("w6_river_run").decor_set, SummitStyles.PALACE)
	for s: BiomeStyle in [peak, palace]:
		for c in _large_areas(s):
			var reddish := c.h * 360.0 <= 45.0 or c.h * 360.0 >= 345.0
			assert_false(reddish and c.s > 0.5 and c.v > 0.7, "%s uses %s" % [s.decor_set, c])
		for area: Color in [s.top_dark, s.top_light, s.sky_top, s.sky_horizon]:
			for rule: String in RULE_COLORS:
				assert_gt(
					_distance(area, RULE_COLORS[rule]), RULE_GAP, "%s %s" % [s.decor_set, rule]
				)
		assert_lt(s.fixed_rock.get_luminance(), s.rock.get_luminance() - 0.1, s.decor_set)
	var volcano := Biome.style(Biome.Id.VOLCANO)
	for pair: Array in [[peak, palace], [peak, volcano], [palace, volcano]]:
		var a := pair[0] as BiomeStyle
		var b := pair[1] as BiomeStyle
		assert_gt(_distance(a.rock, b.rock) + _distance(a.sky_top, b.sky_top), WORLD_GAP)


## O1 の 5 面（ClockworkStyles）: 色の主役が面ごとに違い、かすみは薄く、ルールの色が床と空の上で見分けられる。
## 広場の地方の値は変えない。
func test_the_five_workshops_each_have_their_own_colors() -> void:
	var plaza := Biome.style(Biome.Id.CLOCKWORK)
	assert_true(plaza.metals.is_empty(), "the plaza keeps its brass")
	var made: Array[BiomeStyle] = []
	for stage_id: String in ClockworkStyles.SETS:
		var s := Biome.style_for_stage(stage_id)
		assert_eq(s.id, Biome.Id.CLOCKWORK, stage_id)
		assert_lt(s.fog_density, plaza.fog_density * 0.5, "%s is clear" % stage_id)
		var floor_color := _middle(s, "brass")
		for c: Color in _large_areas(s) + [floor_color, _middle(s, "iron")] as Array[Color]:
			var reddish := c.h * 360.0 <= 45.0 or c.h * 360.0 >= 345.0
			assert_false(reddish and c.s > 0.5 and c.v > 0.7, "%s uses %s" % [stage_id, c])
		for area: Color in [floor_color, s.top_dark, s.top_light, s.sky_top, s.sky_horizon]:
			for rule: String in RULE_COLORS:
				assert_gt(_distance(area, RULE_COLORS[rule]), RULE_GAP, "%s %s" % [stage_id, rule])
		assert_lt(s.fixed_rock.get_luminance(), s.rock.get_luminance() - 0.1, stage_id)
		for other in made:
			var gap := _distance(floor_color, _middle(other, "brass"))
			gap += _distance(_middle(s, "iron"), _middle(other, "iron"))
			gap += _distance(s.sky_top, other.sky_top)
			assert_gt(gap, WORLD_GAP, "%s vs %s" % [s.decor_set, other.decor_set])
		made.append(s)


static func _middle(s: BiomeStyle, kind: String) -> Color:
	return (s.metals[kind][0] as Color).lerp(s.metals[kind][1] as Color, 0.5)
