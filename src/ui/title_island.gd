class_name TitleIsland
extends Node3D
## タイトル専用の動く箱庭。ゲームのモデルと骨格を使い、物理やセーブには触れない。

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
	_camera.size = 7.8
	_camera.environment = _sky()
	add_child(_camera)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -32, 0)
	sun.light_color = Color("#fff1da")
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 28
	add_child(sun)
	for x in range(-3, 4):
		for z in range(-2, 3):
			if x * x + z * z > 10 or (x == 0 and z == 0):
				continue
			_place("grass_cell", Vector3(x, -0.5, z))
			if x * x + z * z < 6:
				_place("rock_cell", Vector3(x, -1.5, z))
	_lift = _place("ability_block", Vector3.DOWN * 0.5)
	ModelLibrary.tint_material(_lift, "Panel", Color("#b696e1"))
	var hero := ModelLibrary.instantiate("traveler")
	_lift.add_child(hero)
	hero.position.y = 0.5
	hero.rotation.y = PI + 0.82
	_traveler = RigAnimator.new(hero)
	_guest = _place("critter_bunny", Vector3(1.55, 0, 0.06), 1.21)
	_guest.rotation.y = PI + 0.04
	_bunny = RigAnimator.new(_guest)
	_place("tree_round", Vector3(-2, 0, -1), 1.1)
	_place("tree_tall", Vector3(2, 0, -1), 0.88)
	_place("hub_fence", Vector3(0, 0, -1.8))
	_place("decor_flower_bush", Vector3(-2.1, 0, 0.65))
	_place("decor_flower_bush", Vector3(2.55, 0, 0.9), 0.55)
	for i in 20:
		var point := Vector3(cos(i * 2.4) * 2.31, 0, sin(i * 2.4) * 1.95)
		_place("flower" if i % 3 else "grass_tuft", point, 0.7 + 0.15 * (i % 4))
	for i in 10:
		_place(
			"decor_cloud_puff",
			Vector3(-12 + i * 2.7, -5 + (i * 7) % 8, -6 - i % 3),
			0.85 + 0.42 * (i % 3)
		)
	var token := RuleToken.new()
	token.action = RuleAction.Kind.JUMP
	_medal = WorldItem.medal_model(token)
	add_child(_medal)
	_process(0.0)


func _sky() -> Environment:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("#63baf0")
	sky.sky_horizon_color = Color("#fff3d3")
	sky.sky_curve = 0.48
	sky.ground_horizon_color = Color("#fff3d3")
	sky.ground_bottom_color = Color("#71b9e2")
	sky.ground_curve = 0.55
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#f8edff")
	env.ambient_light_energy = 0.68
	return env


func _place(asset: String, at: Vector3, factor: float = 1.0) -> Node3D:
	var model := ModelLibrary.instantiate(asset)
	model.position = at
	model.scale = Vector3.ONE * factor
	add_child(model)
	return model


func _process(delta: float) -> void:
	_time += delta
	var orbit := 0.44 + 0.09 * sin(_time * 0.43)
	_camera.position = Vector3(14 * sin(orbit), 6.6, 14 * cos(orbit))
	_camera.look_at(Vector3.UP * 0.55)
	_camera.h_offset = -0.205 * _camera.size * get_viewport().get_visible_rect().size.aspect()
	var cycle := fmod(_time, 5.6)
	var flight := clampf((cycle - 1.5) / 1.55, 0, 1)
	_lift.position.y = -0.5 + 2.05 * 4 * flight * (1 - flight)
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
		start.lerp(Vector3(0, -0.35, 0.55), pass_time)
		+ Vector3(0.75, 0.54, 0.0) * sin(PI * pass_time)
	)
	_medal.rotation.y = orbit + TAU * pass_time
	_medal.scale = Vector3.ONE * (1.15 - smoothstep(0.8, 1.0, pass_time) * 1.14)
	_medal.visible = pass_time < 0.99
