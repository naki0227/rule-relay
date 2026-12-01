class_name WorldThemes
extends RefCounted
## どのステージがどのワールドの見た目か（WorldTheme）を決める。ステージ → ワールド（CampaignPlan.slot）→ 見た目。
## 見た目を作ったワールドだけここに書く。無いワールド・広場・どのワールドにも属さないステージは既定の見た目。
## 中身の方向は docs/world-variety-plan.md の 3（2026-12-01 本人「おすすめ通り」）。数値は仮。


static func for_stage(stage_id: String) -> WorldTheme:
	var slot := CampaignPlan.slot(stage_id)
	return for_world(slot.world_id if slot != null else "")


static func for_world(world_id: String) -> WorldTheme:
	match world_id:
		"w1":
			return meadow_morning()
		"w2":
			return valley_evening()
	return WorldTheme.default()


## W1 はじまりの草原: 朝の澄んだ青空。日はやや低く、光は白っぽい。地面は今の草と土。舞うのは綿毛。
static func meadow_morning() -> WorldTheme:
	var t := WorldTheme.new()
	t.id = "w1"
	t.sky_top = Color("#5d9fe6")
	t.sky_horizon = Color("#e2f0f8")
	t.sky_below = Color("#d4e8f4")
	t.fog_color = Color("#dcebf5")
	t.sun_color = Color(1.0, 0.95, 0.86)
	t.sun_energy = 1.05
	t.sun_rotation = Vector3(deg_to_rad(-36.0), deg_to_rad(-60.0), 0.0)
	t.ambient = Color("#f6f4ea")
	t.mote_tints = [Color("#ffffff"), Color("#f7f3e3"), Color("#eef6e0")]
	return t


## W2 鐘の谷: 夕方の橙の空と長い影。乾いた草、暖かい砂岩と石。舞うのは砂ぼこり。
## 赤は禁止の札だけの色なので、空は橙と桃までにする。
static func valley_evening() -> WorldTheme:
	var t := WorldTheme.new()
	t.id = "w2"
	t.sky_top = Color("#d9885a")
	t.sky_horizon = Color("#fbe1bf")
	t.sky_below = Color("#f2d3b2")
	t.fog_color = Color("#f6dcc0")
	t.fog_density = 0.0055
	t.sun_color = Color(1.0, 0.78, 0.56)
	t.sun_energy = 1.0
	t.sun_rotation = Vector3(deg_to_rad(-24.0), deg_to_rad(-110.0), 0.0)
	t.ambient = Color("#ffe0c2")
	t.ambient_energy = 0.6
	t.mote_tints = [Color("#fff1d6"), Color("#f6d9b0"), Color("#fbe6c8")]
	t.cloud_color = Color("#fff1e2")
	t.cloud_glow = Color("#f4c9a4")
	t.terrain = (
		TerrainPalette
		. with(
			{
				"grass": [Color("#93a566"), Color("#9daf70")],
				"dirt": [Color("#c4895c"), Color("#cc9466")],
				"rock": [Color("#c4a582"), Color("#ceb08e")],
				"sand": [Color("#ecc489"), Color("#f2cf98")],
				"base_dirt": [Color("#ad7950"), Color("#b6845a")],
				"base_sand": [Color("#d6aa72"), Color("#dfb47d")],
				"base_rock": [Color("#a88b6c"), Color("#b29677")],
				"base_deep": [Color("#8f7258"), Color("#997c61")],
			}
		)
	)
	return t
