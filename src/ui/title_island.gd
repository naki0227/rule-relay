class_name TitleIsland
extends Diorama
## タイトル専用の動く箱庭。ゲームの地形・モデル・骨格を使い、物理やセーブには触れない。

var _lift: Node3D
var _medal: Node3D
var _traveler: RigAnimator
var _guest: Node3D
var _bunny: RigAnimator
var _camera: Camera3D
var _time := 0.0


func _ready() -> void:
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = 8.3
	_camera.environment = _sky()
	add_child(_camera)
	add_sun(Color("#fff1da"), 1.15, Vector3(-52, -32, 0))
	var cells := {}
	for x in range(-3, 4):
		for z in range(-3, 3):
			if (x + 0.0) ** 2 + (z + 0.5) ** 2 > 10.5:
				continue
			cells[Vector3i(x, -1, z)] = "grass"
	for cell: Vector2i in [Vector2i(-3, -1), Vector2i(-2, -2), Vector2i(-2, -1), Vector2i(-1, -3)]:
		cells[Vector3i(cell.x, 0, cell.y)] = "grass"
	var ground := add_terrain(cells, Biome.style(Biome.Id.MEADOW))
	ground.position = Vector3(-0.5, 0, -0.5)  # マス（0, 0）の中心（貸した台の真下）を原点にする
	_lift = place("ability_block", Vector3.UP * 0.5)
	ModelLibrary.tint_material(_lift, "Panel", Color("#b696e1"))
	var hero := ModelLibrary.instantiate("traveler")
	_lift.add_child(hero)
	hero.position.y = 0.5
	hero.rotation.y = PI + 0.82
	_traveler = RigAnimator.new(hero)
	_guest = place("critter_bunny", Vector3(1.55, 0, 0.06), 1.21)
	_guest.rotation.y = PI + 0.04
	_bunny = RigAnimator.new(_guest)
	place("tree_round", Vector3(-2.1, 1, -1.6), 1.0)
	place("tree_tall", Vector3(2, 0, -1), 0.88)
	place("hub_fence", Vector3(1.1, 0, -2.3))
	place("hub_lamp", Vector3(-1.05, 0, -1.35), 0.9)
	place("decor_flower_bush", Vector3(-2.1, 0, 0.65))
	place("decor_flower_bush", Vector3(2.55, 0, 0.9), 0.55)
	for i in 20:
		var point := Vector3(cos(i * 2.4) * 2.31, 0, sin(i * 2.4) * 1.95)
		place("flower" if i % 3 else "grass_tuft", point, 0.7 + 0.15 * (i % 4))
	for i in 10:
		place(
			"decor_cloud_puff",
			Vector3(-12 + i * 2.7, -5 + (i * 7) % 8, -6 - i % 3),
			0.85 + 0.42 * (i % 3)
		)
	var token := RuleToken.new()
	token.action = RuleAction.Kind.JUMP
	_medal = WorldItem.medal_model(token)
	add_child(_medal)
	_process(0.0)


## 正射影のカメラでは空（Sky）が 1 点の色に近くなり縞に見えるので、空はカメラの奥の 1 枚の板に描く。
func _sky() -> Environment:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	gradient.colors = PackedColorArray([Color("#5fb4ee"), Color("#bfe3f3"), Color("#fdf1d6")])
	var paint := GradientTexture2D.new()
	paint.gradient = gradient
	paint.fill_from = Vector2(0.5, 0.0)
	paint.fill_to = Vector2(0.5, 1.0)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture = paint
	material.texture_repeat = false
	var quad := QuadMesh.new()
	quad.size = Vector2(_camera.size * 5.0, _camera.size * 1.04)
	quad.material = material
	var backdrop := MeshInstance3D.new()
	backdrop.mesh = quad
	backdrop.position.z = -60.0
	backdrop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_camera.add_child(backdrop)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#bfe3f3")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#f8edff")
	env.ambient_light_energy = 0.68
	return env


func _process(delta: float) -> void:
	_time += delta
	var orbit := 0.44 + 0.09 * sin(_time * 0.43)
	_camera.position = Vector3(14 * sin(orbit), 6.6, 14 * cos(orbit))
	_camera.look_at(Vector3.UP * 0.62)
	_camera.h_offset = -0.205 * _camera.size * get_viewport().get_visible_rect().size.aspect()
	(_camera.get_child(0) as Node3D).position.x = _camera.h_offset
	var cycle := fmod(_time, 5.6)
	var flight := clampf((cycle - 1.5) / 1.55, 0, 1)
	_lift.position.y = 0.5 + 1.45 * 4 * flight * (1 - flight)
	_traveler.play(RigAnimator.HAPPY if flight > 0.0 and flight < 1.0 else RigAnimator.IDLE)
	# メダルを目で追ってから、台に少し遅れて一度だけ跳ぶ。
	var watch := smoothstep(0.35, 1.45, cycle) - smoothstep(3.3, 4.55, cycle)
	_guest.rotation.y = lerpf(PI + 0.04, PI - 1.14, watch)
	if cycle >= 1.83 and cycle < 2.83:
		if _bunny.current != RigAnimator.HOP:
			_bunny.play_once(RigAnimator.HOP)
	elif cycle >= 2.83 and cycle < 3.7:
		_bunny.play(RigAnimator.HAPPY)
	else:
		_bunny.play(RigAnimator.IDLE)
	var pass_time := smoothstep(0.45, 1.45, cycle) - smoothstep(3.15, 4.15, cycle)
	var start := Vector3(0.74, 1.03 + 0.07 * sin(_time * 3), 0.42)
	_medal.position = (
		start.lerp(Vector3(0, 0.6, 0.55), pass_time)
		+ Vector3(0.75, 0.54, 0.0) * sin(PI * pass_time)
	)
	_medal.rotation.y = orbit + TAU * pass_time
	_medal.scale = Vector3.ONE * (1.15 - smoothstep(0.8, 1.0, pass_time) * 1.14)
	_medal.visible = pass_time < 0.99
