class_name WorldCast
extends RefCounted
## ステージの役と、クリア後に町に来る住人を同じモデルで表す。
## 個別の役が指定されているときはそちらを優先（例：霧の峰の鐘を鳴らすうさぎ）。
const MODELS := {
	"bunny": "critter_bunny",
	"lamb": "critter_lamb",
	"mole": "creature_mole",
	"wish": "creature_sprout",
	"kit": "creature_chick"
}
const LABELS := {
	"critter_bunny": "うさぎ",
	"critter_lamb": "子ひつじ",
	"creature_mole": "もぐら",
	"creature_sprout": "芽の精",
	"creature_chick": "ひな"
}
const REGIONS := {
	Biome.Id.MEADOW: ["草原", Color.WHITE],
	Biome.Id.DESERT: ["砂丘", Color("ffddac")],
	Biome.Id.SEA: ["浜辺", Color("b5f2fa")],
	Biome.Id.FOREST: ["木立", Color("d2f5b8")],
	Biome.Id.FLOWER: ["花畑", Color("ffc5df")],
	Biome.Id.SNOW: ["雪原", Color("d5ecff")],
	Biome.Id.CLOUD_RAINBOW: ["虹", Color("ffe6f8")],
	Biome.Id.WATER_CLOUD: ["水雲", Color("cceef3")],
	Biome.Id.CLOCKWORK: ["工房", Color("eac399")],
	Biome.Id.NIGHT: ["星夜", Color("cdc3ff")],
	Biome.Id.GREENHOUSE: ["温室", Color("b1f1d3")],
	Biome.Id.SWAMP: ["沼地", Color("cbe08f")],
	Biome.Id.VOLCANO: ["火の山", Color("d5c2cc")],
	Biome.Id.CASTLE: ["お城", Color("d5dcf6")],
}


static func model_for(stage_id: String, role: StageDef.CreatureSpec) -> String:
	if role.look != Creature.MODEL_KIT and role.look != Creature.MODEL_WISH:
		return role.look
	var slot := CampaignPlan.slot(stage_id)
	if slot == null:
		return role.look
	var words := role.key.split("_")
	for species: String in ["mole", "bunny", "lamb", "kit", "wish"]:
		if words.has(species):
			return MODELS[species]
	if role.look == Creature.MODEL_KIT:
		return MODELS["kit"]
	if role.key == "elder":
		return MODELS["wish"]
	return MODELS[slot.species]


static func label(model: String, id: int) -> String:
	if not LABELS.has(model):
		return ""
	return "%sの%s" % [REGIONS[id][0], LABELS[model]]


static func dress(model: Node3D, kind: String, id: int, tint: Color = Color.WHITE) -> void:
	if not LABELS.has(kind):
		return
	var color := REGIONS[id][1] as Color
	if tint != Color.WHITE:
		color = color.lerp(tint, 0.65)
	if color == Color.WHITE:
		return
	if kind == Creature.MODEL_CHICK:
		# 黄の羽だけに地域の色を乗せる。くちばし、頬、瞳、水色の羽先は残す。
		var body := model.find_child("Body", true, false) as MeshInstance3D
		var base := body.mesh.surface_get_material(0) as StandardMaterial3D
		var plumage := ShaderMaterial.new()
		plumage.shader = preload("res://assets/shaders/plumage.gdshader")
		plumage.set_shader_parameter("plumage", color)
		plumage.set_shader_parameter("paint", base.albedo_texture)
		body.set_surface_override_material(0, plumage)
	elif kind != "creature_mole":
		ModelLibrary.tint_material(model, "Wool" if kind == "critter_lamb" else "Fur", color)
