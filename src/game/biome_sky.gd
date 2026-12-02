class_name BiomeSky
extends RefCounted
## ワールドの空の飾り（虹・星と月・歯車と湯気・ガラスの枠・光の筋・カモメ）と、景色のメッシュを作る小さな部品
## （docs/adr/0026）。BiomeScenery が呼ぶ。見た目だけで、当たり判定を作らない。
## 置いた物は BiomeScenery（sc）の footprints（すき間のテスト）・_fx（画質で隠す）・_spinners（回す）に残す。


static func surface() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func tri(
	st: SurfaceTool,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	ca: Color,
	cb: Color,
	cc: Color,
	outward: Vector3
) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-8:
		return
	if n.dot(outward) < 0.0:
		var t := b
		b = c
		c = t
		var tc := cb
		cb = cc
		cc = tc
	# Godot は時計回りが表: 外向きの法線 (b-a)×(c-a) の三角形は a, c, b の順に入れる
	st.set_color(ca)
	st.add_vertex(a)
	st.set_color(cc)
	st.add_vertex(c)
	st.set_color(cb)
	st.add_vertex(b)


static func land_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	# 遠くの霧と空気遠近で白く飛びすぎないよう、少しだけ濃くする（色は BiomeStyle のまま）
	m.albedo_color = Color(0.9, 0.9, 0.9)
	return m


## 大きくやわらかい虹の弧（淡い色。光の計算をせず、霧にも溶かさない）。
static func add_rainbow(sc: BiomeScenery, at: Vector3, radius: float, yaw: float) -> void:
	var st := surface()
	var band := radius * 0.035
	var segments := 48
	for k in BiomeScenery.RAINBOW.size():
		var outer := radius - band * k
		var inner := outer - band
		var color := BiomeScenery.RAINBOW[k]
		for i in segments:
			var a0 := PI * i / segments
			var a1 := PI * (i + 1) / segments
			var fade0 := sin(a0) * 0.8 + 0.2
			var fade1 := sin(a1) * 0.8 + 0.2
			var p0 := Vector3(cos(a0) * outer, sin(a0) * outer, 0.0)
			var p1 := Vector3(cos(a1) * outer, sin(a1) * outer, 0.0)
			var q0 := Vector3(cos(a0) * inner, sin(a0) * inner, 0.0)
			var q1 := Vector3(cos(a1) * inner, sin(a1) * inner, 0.0)
			var c0 := Color(color, 0.7 * fade0)
			var c1 := Color(color, 0.7 * fade1)
			for tri: Array in [[p0, p1, q1, c0, c1, c1], [p0, q1, q0, c0, c1, c0]]:
				for v in 3:
					st.set_color(tri[v + 3] as Color)
					st.add_vertex(tri[v] as Vector3)
	var mesh := st.commit()
	var view := MeshInstance3D.new()
	view.name = "Rainbow"
	view.mesh = mesh
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	m.no_depth_test = false
	view.material_override = m
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.position = at
	view.rotation.y = yaw
	sc.add_child(view)
	sc.footprints.append([at, 0.0])


## 星（空のまわりの小さな光の点。1 つの MultiMesh）。空が暗いときだけ見える（_fade_night_sky）。
static func add_stars(
	sc: BiomeScenery, center: Vector3, radius: float, count: int, rng: RandomNumberGenerator
) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(1.6, 1.6)
	sc._stars_material = WorldLook.soft_dot_material(Color("#fff8e6"), false)
	sc._stars_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sc._stars_material.disable_fog = true
	sc._stars_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	quad.material = sc._stars_material
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = quad
	multimesh.instance_count = count
	for i in count:
		var a := rng.randf() * TAU
		var up := rng.randf_range(0.06, 1.0)
		var dir := Vector3(cos(a) * sqrt(1.0 - up * up), up, sin(a) * sqrt(1.0 - up * up))
		var s := rng.randf_range(0.5, 1.6)
		multimesh.set_instance_transform(
			i, Transform3D(Basis.from_scale(Vector3.ONE * s), center + dir * radius)
		)
	var view := MultiMeshInstance3D.new()
	view.name = "Stars"
	view.multimesh = multimesh
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sc.add_child(view)


static func add_moon(sc: BiomeScenery, at: Vector3, radius: float) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	sc._moon_material = StandardMaterial3D.new()
	sc._moon_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sc._moon_material.albedo_color = Color("#fdf6dc")
	sc._moon_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sc._moon_material.disable_fog = true
	sphere.material = sc._moon_material
	var moon := MeshInstance3D.new()
	moon.name = "Moon"
	moon.mesh = sphere
	moon.position = at
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sc.add_child(moon)
	sc.footprints.append([at, radius])


## 遠くで回る真ちゅうの歯車（縦に立つ。画質の低では止める）。
static func add_gear(
	sc: BiomeScenery, at: Vector3, radius: float, facing: float, speed: float
) -> void:
	var st := surface()
	var teeth := 14
	var thick := radius * 0.16
	var brass := Color("#c8aa63")
	var deep := Color("#9a7f48")
	var segments := teeth * 4
	for i in segments:
		var a0 := TAU * i / segments
		var a1 := TAU * (i + 1) / segments
		var tooth := (i % 4) < 2
		var r := radius * (1.12 if tooth else 1.0)
		var hub := radius * 0.28
		for z: float in [-thick, thick]:
			var o0 := Vector3(cos(a0) * r, sin(a0) * r, z)
			var o1 := Vector3(cos(a1) * r, sin(a1) * r, z)
			var h0 := Vector3(cos(a0) * hub, sin(a0) * hub, z)
			var h1 := Vector3(cos(a1) * hub, sin(a1) * hub, z)
			var face := Vector3(0.0, 0.0, signf(z))
			tri(st, h0, o0, o1, deep, brass, brass, face)
			tri(st, h0, o1, h1, deep, brass, deep, face)
		var e0 := Vector3(cos(a0) * r, sin(a0) * r, -thick)
		var e1 := Vector3(cos(a1) * r, sin(a1) * r, -thick)
		var f0 := Vector3(cos(a0) * r, sin(a0) * r, thick)
		var f1 := Vector3(cos(a1) * r, sin(a1) * r, thick)
		var rim := Vector3(cos((a0 + a1) * 0.5), sin((a0 + a1) * 0.5), 0.0)
		tri(st, e0, e1, f1, deep, deep, deep, rim)
		tri(st, e0, f1, f0, deep, deep, deep, rim)
	st.index()
	st.generate_normals()
	var gear := MeshInstance3D.new()
	gear.name = "Gear"
	gear.mesh = st.commit()
	var m := land_material()
	m.metallic = 0.6
	m.roughness = 0.45
	gear.material_override = m
	gear.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gear.position = at
	gear.rotation.y = -facing + PI * 0.5
	sc.add_child(gear)
	sc._spinners.append([gear, speed, Vector3.BACK])
	sc.footprints.append([at, radius * 1.12])


## 湯気（ゆっくり上る白い粒。画質の低では出さない）。
static func add_steam(sc: BiomeScenery, at: Vector3) -> void:
	var steam := GPUParticles3D.new()
	steam.name = "Steam"
	steam.amount = 14
	steam.lifetime = 5.0
	steam.preprocess = 5.0
	steam.position = at
	steam.visibility_aabb = AABB(Vector3(-8, -2, -8), Vector3(16, 20, 16))
	steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 1.2
	process.direction = Vector3(0.2, 1.0, 0.0)
	process.spread = 18.0
	process.initial_velocity_min = 1.2
	process.initial_velocity_max = 2.0
	process.gravity = Vector3(0.15, 0.1, 0.0)
	process.scale_min = 2.5
	process.scale_max = 4.5
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.2, Color(1, 1, 1, 0.55))
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	process.color_ramp = ramp
	steam.process_material = process
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	quad.material = WorldLook.soft_dot_material(Color("#f6f1e6"), true)
	steam.draw_pass_1 = quad
	sc.add_child(steam)
	sc._fx.append(steam)


## 温室のガラスの枠: 遊び場を遠くから囲む大きな白い枠と淡いガラスの板（2 つの面の 1 つのメッシュ）。
static func add_glass_house(
	sc: BiomeScenery, center: Vector3, radius: float, floor_y: float
) -> void:
	var frames := surface()
	var panes := surface()
	var white := Color("#f7f4ec")
	var panels := 14
	var height := 22.0
	var bottom := floor_y - 6.0
	for i in panels:
		var a0 := TAU * i / panels
		var a1 := TAU * (i + 1) / panels
		var p0 := center + Vector3(cos(a0), 0.0, sin(a0)) * radius
		var p1 := center + Vector3(cos(a1), 0.0, sin(a1)) * radius
		p0.y = bottom
		p1.y = bottom
		box(frames, p0 + Vector3(0.0, height * 0.5, 0.0), Vector3(0.5, height, 0.5), white)
		for k in 4:
			var y := bottom + height * (float(k) + 1.0) / 4.0
			beam(frames, Vector3(p0.x, y, p0.z), Vector3(p1.x, y, p1.z), 0.35, white)
		# 屋根の梁（中心へ向かって弧を描いて上る）
		var prev := p0 + Vector3(0.0, height, 0.0)
		for k in range(1, 6):
			var t := float(k) / 5.0
			var q := p0.lerp(Vector3(center.x, p0.y, center.z), t)
			q.y = bottom + height + radius * 0.55 * sin(t * PI * 0.5)
			beam(frames, prev, q, 0.35, white)
			prev = q
		var pane := Color("#d8f1ea", 0.22)
		var lo0 := p0
		var lo1 := p1
		var hi0 := p0 + Vector3(0.0, height, 0.0)
		var hi1 := p1 + Vector3(0.0, height, 0.0)
		tri(panes, lo0, lo1, hi1, pane, pane, pane, (p0 + p1) * 0.5 - center)
		tri(panes, lo0, hi1, hi0, pane, pane, pane, (p0 + p1) * 0.5 - center)
		sc.footprints.append([Vector3(p0.x, bottom, p0.z), 0.5])
	sc._commit(frames, "GlassFrames", land_material())
	var m := land_material()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.05
	m.metallic_specular = 0.9
	sc._commit(panes, "GlassPanes", m)


static func box(st: SurfaceTool, at: Vector3, size: Vector3, color: Color) -> void:
	var h := size * 0.5
	for axis in 3:
		for sgn: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = sgn
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = 1.0
			var v := Vector3.ZERO
			v[(axis + 2) % 3] = 1.0
			var c := at + n * h[axis]
			var du := u * h[(axis + 1) % 3]
			var dv := v * h[(axis + 2) % 3]
			tri(st, c - du - dv, c + du - dv, c + du + dv, color, color, color, n)
			tri(st, c - du - dv, c + du + dv, c - du + dv, color, color, color, n)


## 太さ width の梁（a から b）。
static func beam(st: SurfaceTool, a: Vector3, b: Vector3, width: float, color: Color) -> void:
	var axis := b - a
	if axis.length() < 0.01:
		return
	var up := Vector3.UP if absf(axis.normalized().y) < 0.9 else Vector3.RIGHT
	var s := axis.cross(up).normalized() * width * 0.5
	var t := axis.cross(s).normalized() * width * 0.5
	var corners := [a + s + t, a - s + t, a - s - t, a + s - t]
	for k in 4:
		var p0 := corners[k] as Vector3
		var p1 := corners[(k + 1) % 4] as Vector3
		var n := (p0 + p1) * 0.5 - a
		tri(st, p0, p1, p1 + axis, color, color, color, n)
		tri(st, p0, p1 + axis, p0 + axis, color, color, color, n)


## 森の光の筋（斜めに差しこむ淡い光の帯。加算で重ね、画質の低では隠す）。
static func add_light_shafts(
	sc: BiomeScenery, center: Vector3, reach: float, floor_y: float, rng: RandomNumberGenerator
) -> void:
	var st := surface()
	var sun_dir := Vector3(0.45, -1.0, 0.25).normalized()
	for k in 6:
		var a := rng.randf() * TAU
		var foot := center + Vector3(cos(a), 0.0, sin(a)) * (reach + rng.randf_range(4.0, 20.0))
		foot.y = floor_y - 1.0
		var top := foot - sun_dir * 26.0
		var w := rng.randf_range(1.2, 2.6)
		for side: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
			var off := side * w
			var lit := Color(1.0, 0.97, 0.82, 0.18)
			var faint := Color(1.0, 0.97, 0.82, 0.0)
			st.set_color(lit)
			st.add_vertex(top - off)
			st.set_color(faint)
			st.add_vertex(foot + off)
			st.set_color(lit)
			st.add_vertex(top + off)
			st.set_color(lit)
			st.add_vertex(top - off)
			st.set_color(faint)
			st.add_vertex(foot - off)
			st.set_color(faint)
			st.add_vertex(foot + off)
		sc.footprints.append([foot, w])
	var mesh := st.commit()
	var view := MeshInstance3D.new()
	view.name = "LightShafts"
	view.mesh = mesh
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	view.material_override = m
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sc.add_child(view)
	sc._fx.append(view)


## カモメ（白い V の形。遊び場のまわりを高く大きく回る。画質の低では隠す）。
static func add_gulls(
	sc: BiomeScenery, center: Vector3, radius: float, count: int, rng: RandomNumberGenerator
) -> void:
	var st := surface()
	var white := Color("#fbfcfd")
	var grey := Color("#c9d3dc")
	for side: float in [-1.0, 1.0]:
		var root := Vector3.ZERO
		var mid := Vector3(side * 0.45, 0.12, 0.08)
		var tip := Vector3(side * 0.95, -0.06, 0.18)
		var back := Vector3(0.0, 0.0, 0.22)
		tri(st, root, mid, back, white, white, white, Vector3.UP)
		tri(st, mid, tip, back, white, grey, white, Vector3.UP)
	var mesh := st.commit()
	var m := land_material()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.emission_enabled = true
	m.emission = Color("#9fb4c4")
	m.emission_energy_multiplier = 0.2
	mesh.surface_set_material(0, m)
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = count
	for i in count:
		var a := TAU * float(i) / count + rng.randf_range(-0.3, 0.3)
		var r := radius + rng.randf_range(-3.0, 6.0)
		var p := Vector3(cos(a) * r, rng.randf_range(-2.0, 3.0), sin(a) * r)
		var basis := Basis(Vector3.UP, -a).scaled(Vector3.ONE * rng.randf_range(0.9, 1.3))
		multimesh.set_instance_transform(i, Transform3D(basis, p))
	sc._orbit = Node3D.new()
	sc._orbit.name = "Gulls"
	sc._orbit.position = center
	sc.add_child(sc._orbit)
	var view := MultiMeshInstance3D.new()
	view.name = "GullFlock"
	view.multimesh = multimesh
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sc._orbit.add_child(view)
	sc._orbit_speed = 0.08
	sc._fx.append(sc._orbit)
	sc.footprints.append([center, 0.0])  # 空の上を回る（地面の景色ではない）
