class_name SummitRock
extends RefCounted
## W6 と W8 のステージの岩の見た目。地形の区画のメッシュに上から掛ける（火の山の VolcanoRock と同じ仕組み）。
## 頂点の色（SummitStyles）で、雪・岩・氷、雲・大理石・瑠璃を見分ける。木と葉のセルはそのまま。

const ICE_PEAK := preload("res://assets/shaders/ice_peak.gdshader")
const SKY_PALACE := preload("res://assets/shaders/sky_palace.gdshader")


## 専用の見た目のステージの岩の材質。そうでなければ null。
static func material_for(stage: StageDef) -> ShaderMaterial:
	if stage.overworld != null:
		return null
	var set_name := Biome.style_for_stage(stage.stage_id).decor_set
	if not set_name in [SummitStyles.PEAK, SummitStyles.PALACE]:
		return null
	var mat := ShaderMaterial.new()
	mat.shader = ICE_PEAK if set_name == SummitStyles.PEAK else SKY_PALACE
	mat.set_shader_parameter("grain", TerrainMesher.material().albedo_texture)
	mat.set_shader_parameter("foot", VolcanoRock.foot_of(stage))
	return mat
