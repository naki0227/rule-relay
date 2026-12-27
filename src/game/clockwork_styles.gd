class_name ClockworkStyles
extends RefCounted
## O1「からくり工房」のステージの中だけの見た目の値。面ごとに、組み床・壁の色の主役と空を変える（SummitStyles と同じ考え方。
## 広場の地方とほかの世界は Biome の値のまま）。かすみは薄くし、遠くの塔や橋まで色が分かるようにする。
##
## 迷路の種類の役は同じ: brass = 歩く床、iron = 壁と骨組み、trim = 管・歯車などの差し色、ember = 炉の火（ForgeGlow が光らせる）。
## 1 = 夕焼けの工場（金と黒紫）、2 = 緑青の時計（緑青と焦げ茶）、3 = 真昼の天びん（麦わら色と紺の鋼）、
## 4 = 夜の鋳物工場（黒い鉄と炉の火）、5 = 銅の大歯車（赤銅と白いほうろう）。

const SETS: Dictionary[String, StringName] = {
	"o1_1": &"sunset_works",
	"o1_2": &"verdigris_clock",
	"o1_3": &"noon_scale",
	"o1_4": &"night_foundry",
	"o1_5": &"copper_wheel",
}

static var _made: Dictionary[String, BiomeStyle] = {}


## ステージ用の値。O1 の面でなければ null。
static func of(stage_id: String) -> BiomeStyle:
	if not SETS.has(stage_id):
		return null
	if not _made.has(stage_id):
		var style := Biome.style(Biome.Id.CLOCKWORK).duplicate() as BiomeStyle
		style.decor_set = SETS[stage_id]
		match stage_id:
			"o1_1":
				_sunset_works(style)
			"o1_2":
				_verdigris_clock(style)
			"o1_3":
				_noon_scale(style)
			"o1_4":
				_night_foundry(style)
			_:
				_copper_wheel(style)
		style.below_color = style.sky_below
		_made[stage_id] = style
	return _made[stage_id]


static func _tones(dark: String, light: String, seam: String) -> Array:
	return [Color(dark), Color(light), Color(seam)]


static func _sunset_works(s: BiomeStyle) -> void:
	s.metals = {
		"brass": _tones("#a88d5a", "#dcc692", "#574536"),
		"iron": _tones("#3a3145", "#64566f", "#1f1a28"),
		"trim": _tones("#8a5347", "#c08a74", "#4a2c2a"),
	}
	s.sky_top = Color("#41386f")
	s.sky_horizon = Color("#f0b9a4")
	s.sky_below = Color("#7d5f86")
	s.fog_color = Color("#b98a98")
	s.fog_density = 0.0022
	s.sun_color = Color(1.0, 0.86, 0.74)
	s.sun_elevation = 24.0
	s.sun_energy = 1.35
	s.ambient = Color("#d9c3dc")
	s.ambient_energy = 0.75
	s.cloud = Color("#f3c4bb")
	s.rock = Color("#6d5f70")
	s.underside = Color("#3b3143")
	s.fixed_rock = Color("#2c2533")
	s.top_dark = Color("#8c7c82")
	s.top_light = Color("#b7a49e")


static func _verdigris_clock(s: BiomeStyle) -> void:
	s.metals = {
		"brass": _tones("#4d7a6c", "#8db5a0", "#2d463f"),
		"iron": _tones("#4a382f", "#7b6250", "#2a1f1a"),
		"enamel": _tones("#dcd3bd", "#fbf5e6", "#a39781"),
		"trim": _tones("#a77f3f", "#dfb969", "#5e4626"),
	}
	s.sky_top = Color("#5d83a6")
	s.sky_horizon = Color("#f3ead0")
	s.sky_below = Color("#8fa9a4")
	s.fog_color = Color("#c3cdbd")
	s.fog_density = 0.0016
	s.sun_color = Color(1.0, 0.95, 0.82)
	s.sun_elevation = 40.0
	s.sun_energy = 1.25
	s.ambient = Color("#e9efe2")
	s.ambient_energy = 0.7
	s.cloud = Color("#fbf6e6")
	s.rock = Color("#7d8b7d")
	s.underside = Color("#4b4a40")
	s.fixed_rock = Color("#3b3f3a")
	s.top_dark = Color("#6f9080")
	s.top_light = Color("#a2bfa8")


static func _noon_scale(s: BiomeStyle) -> void:
	s.metals = {
		"brass": _tones("#a8935f", "#dcc890", "#5a4c2e"),
		"iron": _tones("#27406f", "#5678ac", "#16233f"),
		"trim": _tones("#cfd5dc", "#f8fafc", "#8b96a6"),
	}
	s.sky_top = Color("#2f74c4")
	s.sky_horizon = Color("#d8ecf8")
	s.sky_below = Color("#7fb0dc")
	s.fog_color = Color("#a9cbe8")
	s.fog_density = 0.0014
	s.sun_color = Color(1.0, 0.97, 0.9)
	s.sun_elevation = 52.0
	s.sun_energy = 1.1
	s.ambient = Color("#e6f0fb")
	s.ambient_energy = 0.7
	s.cloud = Color("#ffffff")
	s.rock = Color("#7c8aa3")
	s.underside = Color("#3d4a66")
	s.fixed_rock = Color("#2c3650")
	s.top_dark = Color("#8f9db5")
	s.top_light = Color("#c3cede")


static func _night_foundry(s: BiomeStyle) -> void:
	s.metals = {
		"brass": _tones("#6f6a6c", "#a69f9d", "#3a3638"),
		"iron": _tones("#34333d", "#5f5d6b", "#17161c"),
		"trim": _tones("#6e4238", "#a06a56", "#38201c"),
	}
	s.sky_top = Color("#1d1a2b")
	s.sky_horizon = Color("#8a5250")
	s.sky_below = Color("#3a2a36")
	s.fog_color = Color("#5a3b42")
	s.fog_density = 0.0022
	s.sun_color = Color(1.0, 0.82, 0.7)
	s.sun_elevation = 38.0
	s.sun_energy = 0.95
	s.ambient = Color("#d6c8d8")
	s.ambient_energy = 1.25
	s.cloud = Color("#7c6068")
	s.rock = Color("#5c5358")
	s.underside = Color("#2b2429")
	s.fixed_rock = Color("#211c22")
	s.top_dark = Color("#5f575c")
	s.top_light = Color("#8b8081")


static func _copper_wheel(s: BiomeStyle) -> void:
	s.metals = {
		"brass": _tones("#93594a", "#cd937f", "#55302a"),
		"iron": _tones("#c9c4b6", "#f3efe4", "#8d8a82"),
		"trim": _tones("#1f5560", "#4f8f98", "#123038"),
	}
	s.sky_top = Color("#1f7f94")
	s.sky_horizon = Color("#cfeee4")
	s.sky_below = Color("#5aa3a8")
	s.fog_color = Color("#93cbc8")
	s.fog_density = 0.0014
	s.sun_color = Color(1.0, 0.94, 0.82)
	s.sun_elevation = 44.0
	s.sun_energy = 1.1
	s.ambient = Color("#dff0ee")
	s.ambient_energy = 0.6
	s.cloud = Color("#f4fffb")
	s.rock = Color("#8f9c98")
	s.underside = Color("#46595a")
	s.fixed_rock = Color("#33464a")
	s.top_dark = Color("#9aa8a2")
	s.top_light = Color("#cbd4cb")
