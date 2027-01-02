class_name WindVisual
extends Node3D
## 風の見た目: 風上の端に立つかざぐるま（Blender の骨格付きモデル wind_fan。羽根は「spin」で回る）と、
## 範囲を流れていく木の葉（CPUParticles3D。葉の形は wind_leaf）。当たり判定は持たない。
## 脈打つ風は、吹いていない間は葉を止め、かざぐるまをゆっくりにする（時計は NatureField.clock）。

const SPIN := &"spin"
## 吹いていない間のかざぐるまの回る速さ（倍率）。止めきらず、風がまた来ることを見せる。
const CALM_SPIN: float = 0.12
## 吹き上げの煙: 下は溶岩に照らされた色、上は灰色に薄れる。上の端では横へ広がって、昇れる高さを見せる。
const SMOKE_LOW := Color(1.0, 0.7, 0.5)
const SMOKE_HIGH := Color(0.86, 0.83, 0.86)
const SMOKE_ALPHA := 0.34

static var _puff_texture: ImageTexture

var spec: NatureLayout.WindSpec
var field: NatureField
var leaves: CPUParticles3D
## 吹き上げの上の端の、煙の笠（真上への風だけ）
var cap: CPUParticles3D
var fan: Node3D
var _rig: RigAnimator
var _spin: float = 1.0


func setup(p_spec: NatureLayout.WindSpec, p_field: NatureField) -> void:
	spec = p_spec
	field = p_field
	name = "Wind"


func _ready() -> void:
	if spec.is_updraft():
		_build_updraft()
		return
	var area := spec.area()
	var dir := Vector3(spec.direction)
	leaves = CPUParticles3D.new()
	leaves.name = "Leaves"
	leaves.mesh = ModelLibrary.mesh("wind_leaf")
	leaves.position = area.get_center()
	leaves.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	leaves.emission_box_extents = area.size * 0.5
	leaves.direction = dir
	leaves.spread = 12.0
	leaves.gravity = Vector3(0.0, -0.25, 0.0)
	leaves.initial_velocity_min = spec.strength * 0.9
	leaves.initial_velocity_max = spec.strength * 1.3
	leaves.angular_velocity_min = -220.0
	leaves.angular_velocity_max = 220.0
	leaves.scale_amount_min = 0.7
	leaves.scale_amount_max = 1.3
	var length := absf(area.size.dot(dir.abs()))
	leaves.lifetime = maxf(length / spec.strength, 0.6)
	leaves.amount = clampi(int(area.size.x * area.size.z * 0.5), 6, 64)
	leaves.local_coords = false
	add_child(leaves)
	fan = ModelLibrary.instantiate("wind_fan")
	fan.name = "Fan"
	# 風上の端の真ん中に、風下（モデルの正面 -Z）を向けて立てる
	var upwind := area.get_center() - dir * (absf(area.size.dot(dir.abs())) * 0.5 - 0.5)
	fan.position = Vector3(upwind.x, area.position.y, upwind.z)
	fan.rotation.y = atan2(-dir.x, -dir.z)
	add_child(fan)
	_rig = RigAnimator.new(fan)
	if _rig.has(SPIN):
		_rig.player.get_animation(SPIN).loop_mode = Animation.LOOP_LINEAR
		_rig.play(SPIN)
	_update(0.0)


## 吹き上げ: かざぐるまの代わりに、範囲を昇るやわらかい煙のかたまりと、上の端で横へ広がる煙の笠。
func _build_updraft() -> void:
	var area := spec.area()
	var middle := area.get_center()
	var wide := minf(area.size.x, area.size.z)
	leaves = _smoke("Updraft", wide * 0.62)
	leaves.position = Vector3(middle.x, area.position.y + 0.3, middle.z)
	leaves.emission_box_extents = Vector3(area.size.x * 0.28, 0.3, area.size.z * 0.28)
	leaves.direction = Vector3.UP
	leaves.spread = 3.0
	leaves.initial_velocity_min = spec.strength * 0.42
	leaves.initial_velocity_max = spec.strength * 0.55
	leaves.lifetime = maxf(area.size.y / (spec.strength * 0.5), 0.8)
	leaves.preprocess = leaves.lifetime
	leaves.amount = clampi(int(area.size.y * 2.6), 14, 60)
	leaves.scale_amount_curve = _curve([Vector2(0.0, 0.5), Vector2(0.5, 0.85), Vector2(1.0, 1.15)])
	leaves.color_ramp = _ramp(SMOKE_LOW, SMOKE_HIGH, 0.12, 0.8)
	add_child(leaves)
	# 笠: 風の止まる高さで横へ流れて消える。人も石もこの高さで止まる
	cap = _smoke("Cap", wide * 0.6)
	cap.position = Vector3(middle.x, area.end.y - 0.35, middle.z)
	cap.emission_box_extents = Vector3(area.size.x * 0.3, 0.1, area.size.z * 0.3)
	cap.direction = Vector3.RIGHT
	cap.spread = 180.0
	cap.flatness = 1.0
	cap.initial_velocity_min = 0.5
	cap.initial_velocity_max = 1.0
	cap.lifetime = 2.6
	cap.preprocess = 2.6
	cap.amount = 18
	cap.scale_amount_curve = _curve([Vector2(0.0, 0.6), Vector2(1.0, 1.2)])
	cap.color_ramp = _ramp(SMOKE_HIGH, SMOKE_HIGH, 0.3, 0.55)
	add_child(cap)
	_update(0.0)


## 縁の透ける丸い煙の粒。粒の形は、舞う粒（WorldLook.soft_dot_material）と同じ。
func _smoke(label: String, size: float) -> CPUParticles3D:
	var paint := WorldLook.soft_dot_material(Color.WHITE, true)
	paint.albedo_texture = _smoke_texture()
	# 中に入ったとき画面を白くふさがない。岩に刺さった粒の切り口も見せない
	paint.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	paint.distance_fade_min_distance = 1.0
	paint.distance_fade_max_distance = 6.0
	paint.proximity_fade_enabled = true
	paint.proximity_fade_distance = 0.8
	var puff := QuadMesh.new()
	puff.size = Vector2.ONE * size
	puff.material = paint
	var smoke := CPUParticles3D.new()
	smoke.name = label
	smoke.mesh = puff
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	smoke.gravity = Vector3.ZERO
	smoke.angle_min = 0.0
	smoke.angle_max = 360.0
	smoke.angular_velocity_min = -25.0
	smoke.angular_velocity_max = 25.0
	smoke.scale_amount_min = 0.75
	smoke.scale_amount_max = 1.3
	smoke.local_coords = false
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return smoke


## もくもくした煙の粒: まるい輪かくを、むらで崩した白。
static func _smoke_texture() -> ImageTexture:
	if _puff_texture != null:
		return _puff_texture
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.045
	noise.fractal_octaves = 3
	var side := 64
	var image := Image.create(side, side, false, Image.FORMAT_RGBA8)
	for y in side:
		for x in side:
			var out := (
				Vector2(x + 0.5, y + 0.5).distance_to(Vector2.ONE * side * 0.5) / (side * 0.5)
			)
			var lump := noise.get_noise_2d(x, y)
			var body := 1.0 - smoothstep(0.25, 0.95, out + lump * 0.45)
			var shade := clampf(0.86 + lump * 0.5 - (float(y) / side - 0.5) * 0.35, 0.0, 1.0)
			image.set_pixel(
				x, y, Color(shade, shade, shade, body * (1.0 - smoothstep(0.8, 1.0, out)))
			)
	image.generate_mipmaps()
	_puff_texture = ImageTexture.create_from_image(image)
	return _puff_texture


static func _curve(points: Array[Vector2]) -> Curve:
	var curve := Curve.new()
	curve.max_value = 2.0
	for point in points:
		curve.add_point(point)
	return curve


## 現れて（full_at で濃くなり）、fade_from から薄れて消える色。
static func _ramp(from: Color, to: Color, full_at: float, fade_from: float) -> Gradient:
	var ramp := Gradient.new()
	ramp.set_color(0, Color(from, 0.0))
	ramp.set_color(1, Color(to, 0.0))
	ramp.add_point(full_at, Color(from, SMOKE_ALPHA))
	ramp.add_point(fade_from, Color(from.lerp(to, 0.85), SMOKE_ALPHA * 0.8))
	return ramp


func _process(delta: float) -> void:
	_update(delta)


func is_blowing() -> bool:
	return spec.is_blowing(field.clock)


func _update(delta: float) -> void:
	var blowing := is_blowing()
	leaves.emitting = blowing
	if cap != null:
		cap.emitting = blowing
	if _rig == null:
		return
	_spin = move_toward(_spin, 1.0 if blowing else CALM_SPIN, delta * 2.0)
	if _rig.has(SPIN):
		_rig.play(SPIN, _spin * spec.strength / NatureTuning.WIND_STRENGTH)
