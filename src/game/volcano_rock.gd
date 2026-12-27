class_name VolcanoRock
extends RefCounted
## 火の山のステージの岩の見た目（assets/shaders/volcano_rock.gdshader）。地形の区画のメッシュに上から掛ける。
## 溶岩の池・流れ・滝の近くを、灯りを増やさずに照り返しで明るくする。ほかの世界・広場には使わない。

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
	var low := PackedVector3Array()
	var high := PackedVector3Array()
	var reach := PackedFloat32Array()
	for pool in stage.nature.waters:
		if pool.liquid == &"lava":
			low.append(Vector3(pool.min_cell))
			high.append(Vector3(pool.max_cell + Vector3i.ONE))
			reach.append(POOL_REACH)
	for fall in stage.nature.falls:
		if fall.liquid == &"lava":
			var half := Vector3(fall.direction).cross(Vector3.UP).abs() * fall.width * 0.5
			var foot := Vector3(fall.lip.x, fall.bottom, fall.lip.z)
			low.append(foot - half)
			high.append(fall.lip + half)
			reach.append(FALL_REACH)
	assert(low.size() <= MOST, "too many lava areas for the rock shader: %d" % low.size())
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("grain", TerrainMesher.material().albedo_texture)
	mat.set_shader_parameter("lava_low", low)
	mat.set_shader_parameter("lava_high", high)
	mat.set_shader_parameter("lava_reach", reach)
	mat.set_shader_parameter("lava_count", low.size())
	mat.set_shader_parameter("foot", foot_of(stage))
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
