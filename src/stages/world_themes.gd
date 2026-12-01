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
			return volcano_foothills()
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


## W2 火山のふもと（2026-12-01 本人「もっと極端にしていい。火山とか」。ワールドの名前を変えるのは別の作業）:
## 夕焼けのような橙の空と長い影、黒い岩と灰、暖かい火の粉。溶岩は橙と黄（赤は禁止の札だけの色なので使わない）。
## 黒くしすぎると、ブロックと照準の輪郭が読みにくいので、岩は灰がかった焦げ茶にとどめる。
static func volcano_foothills() -> WorldTheme:
	var t := WorldTheme.new()
	t.id = "w2"
	t.sky_top = Color("#7e6577")
	t.sky_horizon = Color("#f4ad73")
	t.sky_below = Color("#c99a86")
	t.fog_color = Color("#c4a092")
	t.fog_density = 0.0075
	t.sun_color = Color(1.0, 0.84, 0.66)
	t.sun_energy = 1.15
	t.sun_rotation = Vector3(deg_to_rad(-30.0), deg_to_rad(-110.0), 0.0)
	t.ambient = Color("#f0d6cc")
	t.ambient_energy = 0.5
	t.mote_tints = [Color("#ffc65c"), Color("#ff9e45"), Color("#fff0c8")]
	t.cloud_color = Color("#8f8086")
	t.cloud_glow = Color("#e09a72")
	t.terrain = (
		TerrainPalette
		. with(
			{
				"grass": [Color("#6f6c60"), Color("#7a776a")],
				"dirt": [Color("#5a4b46"), Color("#655550")],
				"rock": [Color("#55504f"), Color("#615b5a")],
				"sand": [Color("#9a9290"), Color("#a59d9b")],
				"base_dirt": [Color("#4b3e3a"), Color("#554742")],
				"base_sand": [Color("#827a78"), Color("#8d8583")],
				"base_rock": [Color("#47423f"), Color("#514c49")],
				"base_deep": [Color("#3a3536"), Color("#433e3f")],
			}
		)
	)
	return t
