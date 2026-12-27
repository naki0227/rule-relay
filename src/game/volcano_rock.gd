class_name VolcanoRock
extends RefCounted
## 火の山のステージの岩の見た目（assets/shaders/volcano_rock.gdshader）。地形の区画のメッシュに上から掛ける。
## 溶岩の池・流れ・滝の近くを、灯りを増やさずに照り返しで明るくする。広場の W7 の地方は HubLook が使う。

const SHADER := preload("res://assets/shaders/volcano_rock.gdshader")
## シェーダーの MOST と同じ。
const MOST := 40
## 照り返しの届く距離（m）。滝は立っているぶん遠くまで届く。
const POOL_REACH := 4.5
const FALL_REACH := 7.0


## 火の山のステージの岩の材質。火の山でなければ null。
static func material_for(stage: StageDef) -> ShaderMaterial:
	if stage.overworld != null:
		return null
	if Biome.style_for_stage(stage.stage_id).id != Biome.Id.VOLCANO:
		return null
	var hot: Array = []
	for pool in stage.nature.waters:
		if pool.liquid == &"lava":
			hot.append([Vector3(pool.min_cell), Vector3(pool.max_cell + Vector3i.ONE), POOL_REACH])
	for fall in stage.nature.falls:
		if fall.liquid == &"lava":
			var half := Vector3(fall.direction).cross(Vector3.UP).abs() * fall.width * 0.5
			var foot := Vector3(fall.lip.x, fall.bottom, fall.lip.z)
			hot.append([foot - half, fall.lip + half, FALL_REACH])
	return make(hot, foot_of(stage))


## 熱い所（[[最小, 最大, 照り返しの届く距離], ...]）と地形のいちばん下から作る（広場の地方にも使う。HubLook）。
static func make(hot: Array, foot: float) -> ShaderMaterial:
	var low := PackedVector3Array()
	var high := PackedVector3Array()
	var reach := PackedFloat32Array()
	for area: Array in hot:
		low.append(area[0] as Vector3)
		high.append(area[1] as Vector3)
		reach.append(float(area[2]))
	assert(low.size() <= MOST, "too many lava areas for the rock shader: %d" % low.size())
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("grain", TerrainMesher.material().albedo_texture)
	mat.set_shader_parameter("lava_low", low)
	mat.set_shader_parameter("lava_high", high)
	mat.set_shader_parameter("lava_reach", reach)
	mat.set_shader_parameter("lava_count", low.size())
	mat.set_shader_parameter("foot", foot)
	return mat


## 地形のいちばん下の高さ。
static func foot_of(stage: StageDef) -> float:
	var low := INF
	for box: Array in stage.terrain_boxes:
		low = minf(low, float((box[0] as Vector3i).y))
	return low


## 低い所にたまる霧を、地形より下へ下げる（地下の洞くつを白くかすませない）。
static func clear_the_caves(stage: StageDef, environment: Environment) -> void:
	environment.fog_height = foot_of(stage) - 4.0
