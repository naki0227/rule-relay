class_name BiomeStyle
extends Resource
## ワールドごとの見た目の値（地形の色・岩の層・縁の飾りの量・空・霧・日の光・水の色・飾りの組）。
## 値だけを持ち、ルール・当たり判定には何も効かない（docs/adr/0024-natural-terrain-and-biomes.md）。
## 作るのは Biome.style(id)。地形（TerrainMesher）は、セルごとにこの値から色と形の揺らぎを決める。
## 空・霧・日の光・環境光・雲の色・舞う粒は WorldLook.apply_style が使う（広場は人のいる地方の値へなめらかに移す）。
## まわりの景色（遠い島・下の雲の海や水・空の飾り）は BiomeScenery、飾りの組は BiomeDecor（docs/adr/0026）。

## 上面（草・砂・雪など）の色。dark と light の間を、広いむら（top_variation）とセルごとの揺らぎで混ぜる。
@export var top_dark: Color = Color("#6faa4c")
@export var top_light: Color = Color("#a9d673")
## 上面のむらの強さ（0 = 一色、1 = dark〜light の全部）。
@export_range(0.0, 1.0) var top_variation: float = 0.7
## 上面の縁が少し外へはみ出す量（m）。草の「かさ」。雪・砂は小さく、岩は 0。
@export var cap_overhang: float = 0.08
## 上面の色が側面へ垂れる深さ（m）。
@export var cap_lip: float = 0.2
## 側面の土の色（上面のすぐ下）と、深い所の岩の層の色（高さで繰り返す）。
@export var soil: Color = Color("#a8774c")
@export var strata: Array[Color] = [Color("#b8a58a"), Color("#a69378"), Color("#c2b195")]
## 層の 1 枚の厚さ（m）。
@export var strata_height: float = 0.5
## 岩のセル（rock）の色。
@export var rock: Color = Color("#b3a48e")
## 動かせない縁のセル（StageDef.fixed_cells）の色。岩より暗く冷たくして、能力を渡せないと分かるようにする。
@export var fixed_rock: Color = Color("#8e8a86")
## 砂のセル（sand）と氷のセル（ice）の上面。
@export var sand: Color = Color("#e6c995")
@export var ice: Color = Color("#cfe9f5")
## 島の底の岩（下へすぼまる部分）の色。
@export var underside: Color = Color("#8c7863")
## 縁の飾り（小石・垂れた根）の多さ（0〜1。外に面した縁のマスあたりの確率）。
@export_range(0.0, 1.0) var edge_detail: float = 0.35
## 垂れた根の色（雪や砂のワールドでは、つららや乾いた根の色にする）。
@export var root_color: Color = Color("#6f5236")
## 縁の小石の色。
@export var pebble: Color = Color("#c9bca6")
## 組んだ床と壁の色 {種類: [暗い, 明るい, 継ぎ目]}。無い種類は TerrainMesher.METALS のまま。
@export var metals: Dictionary = {}
## どのバイオームか（Biome.Id。舞う粒・空の飾り・景色の形を選ぶ）。
@export var id: int = 0
## 空と空気（WorldLook.apply_style）。
@export var sky_top: Color = Color("#4a90e2")
@export var sky_horizon: Color = Color("#cde4f3")
## 地平線より下の空（島の下に見える色）。
@export var sky_below: Color = Color("#c4def0")
@export var fog_color: Color = Color("#cfe3f0")
@export var fog_density: float = 0.0045
@export var sun_color: Color = Color(1.0, 0.92, 0.79)
## 日の光の高さ（度。水平からの角度）と向き（度。北 0 から時計回り）と強さ。
@export var sun_elevation: float = 48.0
@export var sun_yaw: float = -35.0
@export var sun_energy: float = 1.1
## 環境光（影の側の明るさ）。夜でもメダル・禁止・光の柱が読める明るさを残す。
@export var ambient: Color = Color("#fff0da")
@export var ambient_energy: float = 0.55
## 島のまわりの遠い雲の色。
@export var cloud: Color = Color("#fbfdff")
## 水の色（WaterVisual の水面と、底へ向かう濃い色）。
@export var water: Color = Color("#7cc4e4")
@export var water_deep: Color = Color("#4f8fc0")
## 島の下: &"haze"（霧だけ）・&"water"（水面。島が水から立つ）・&"clouds"（雲の海）・&"lava"（溶岩の海）・&"poison"（毒の沼）。
@export var below: StringName = &"haze"
## 下の水面・雲の海の色。
@export var below_color: Color = Color("#c4def0")
## まわりの遠い地形の形（BiomeScenery）: &"hills"・&"mesas"・&"atolls"・&"tall_hills"・&"peaks"・
## &"cloud_isles"・&"machine_isles"・&"star_isles"・&"glass_isles"。
@export var scenery: StringName = &"hills"
## 遠い島から落ちる滝の数（0 なら無し）。
@export var waterfalls: int = 1
## 飾りの組の名前（BiomeDecor.SETS は id で引く。名前は表示と確かめ用）。
@export var decor_set: StringName = &"meadow"
## 作りかけ（色だけ仮）なら true。2026-12-02 の第 2 段階で全部を作り込んだので、いまは全部 false。
@export var provisional: bool = false


## 上面の色（mix 0〜1）。
func top_color(mix: float) -> Color:
	return top_dark.lerp(top_light, clampf(mix, 0.0, 1.0))


## 高さ y の層の色（なめらかに次の層へ移る）。
func strata_color(y: float) -> Color:
	if strata.is_empty():
		return rock
	var t := y / maxf(strata_height, 0.05)
	var i := floori(t)
	var f := smoothstep(0.7, 1.0, t - i)
	var a := strata[posmod(i, strata.size())]
	var b := strata[posmod(i + 1, strata.size())]
	return a.lerp(b, f)
