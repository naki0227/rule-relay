class_name CaveMouth
extends Node3D
## 広場の洞くつの口の見た目（docs/adr/0027）。山と口のくぼみは地形のセル（当たり判定あり。Overworld._mountains）で、
## これはくぼみの内側に張る暗い内張り・奥の明かり・口のまわりの縁石と、ワールドらしい飾り（つらら・つる・根・
## 真鍮の管・城の門・溶岩の割れ目・白い柱・星）だけ。どれも岩の面・天井・床に沿って付いていて、歩く所に出ない（当たり判定は要らない）。
## - 開いている洞くつ: 奥がそのワールドの色でやわらかく光る
## - 閉じている洞くつ（地方が開いていない）: 奥は暗いまま
## - 次に遊ぶステージの洞くつ: 口の上から光の柱（夕日の色。前の「つぎはここ」の門の柱と同じ）と、強い明かり
## 内張りは影を受けない（unshaded）。くぼみは天井の下の面が無い地形なので、内張りの天井で中を暗く見せる。
## 置物（立て札・両わきの飾り）は OverworldDressing が置く（CaveDecor）。

## 次に遊ぶ洞くつの光の柱（前の門の柱と同じ色と薄め方）。口の上（山の上より上）から立てる
const NEXT_BEAM_HEIGHT: float = 16.0
const NEXT_BEAM_BASE: float = 5.0
const NEXT_BEAM_TINT := Color("#f09a45")
const NEXT_BEAM_FADE_NEAR: float = 3.0
const NEXT_BEAM_FADE_FAR: float = 9.0
## 内張りを岩の面から離す量（m。地形の面のでこぼこ ±0.1 m より内側）
const INSET := 0.12
## 奥の壁だけは大きめに離す（崖のうねりで岩の面が内張りを突き抜けて見えた）
const BACK_INSET := 0.32

## ワールド → 奥の明かりの色
const GLOW := {
	"w1": Color("#ffe7a8"),
	"w2": Color("#ffc98a"),
	"w3": Color("#7fe6e0"),
	"w4": Color("#c8f08a"),
	"w5": Color("#ffb45e"),
	"w6": Color("#5fc4ff"),
	"w7": Color("#ff6a3a"),
	"w8": Color("#fff0c0"),
	"o1": Color("#ffd27a"),
	"o2": Color("#b9b4ff"),
	"o3": Color("#b4f2a0"),
}

var spec: OverworldLayout.CaveSpec
var _style: BiomeStyle


func setup(p_spec: OverworldLayout.CaveSpec) -> void:
	spec = p_spec
	name = "Cave_%s" % spec.world_id
	position = spec.position
	rotation.y = spec.facing  # この節の -Z が外、+Z が奥
	_style = Biome.style_for_hub_world(spec.world_id)


func _ready() -> void:
	_build()


## 開き方・次に遊ぶ印が変わったら作り直す（寄り道のワールドの入口を見つけたとき）。
func refresh() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_build()


func has_next_beam() -> bool:
	return get_node_or_null(^"NextBeam") != null


func has_glow() -> bool:
	return get_node_or_null(^"Glow") != null


func _build() -> void:
	var lining := MeshInstance3D.new()
	lining.name = "Lining"
	lining.mesh = _lining_mesh()
	lining.material_override = _unshaded(false)
	lining.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lining)
	var trim := MeshInstance3D.new()
	trim.name = "Trim"
	trim.mesh = _trim_mesh()
	trim.material_override = _unshaded(false)
	add_child(trim)
	if spec.open:
		var glow := MeshInstance3D.new()
		glow.name = "Glow"
		glow.mesh = _glow_mesh(1.0 if spec.next else 0.7)
		glow.material_override = _unshaded(true)
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(glow)
	if spec.next:
		var beam := LightColumn.make(
			"NextBeam",
			Color(NEXT_BEAM_TINT, 0.45),
			0.5,
			0.2,
			NEXT_BEAM_HEIGHT,
			NEXT_BEAM_FADE_NEAR,
			NEXT_BEAM_FADE_FAR
		)
		beam.position = Vector3(0.0, NEXT_BEAM_BASE + NEXT_BEAM_HEIGHT * 0.5, 0.6)
		add_child(beam)


# --- 形（この節の座標: x = 横、y = 上、-z = 外。口の面は z = 0、奥の壁は z = MOUTH_DEPTH） ------------


func _half() -> float:
	return HubPlan.MOUTH_WIDTH * 0.5 - INSET


func _depth() -> float:
	return float(HubPlan.MOUTH_DEPTH) - BACK_INSET


func _top() -> float:
	return float(HubPlan.MOUTH_HEIGHT) - INSET * 0.5


## 暗い内張り（床・両側・奥・天井）。奥ほど暗い。
func _lining_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dark := _style.rock.darkened(0.78)
	var mouth := _style.rock.darkened(0.45)
	if not spec.open:
		dark = dark.darkened(0.3)
	var h := _half()
	var d := _depth()
	var t := _top()
	var front := 0.05
	# 天井（下向き）・両側（内向き）・奥の壁・床（上向き。少し浮かせる）
	_quad(
		st,
		[Vector3(-h, t, front), Vector3(h, t, front), Vector3(h, t, d), Vector3(-h, t, d)],
		[mouth, mouth, dark, dark]
	)
	_quad(
		st,
		[Vector3(-h, 0.0, d), Vector3(-h, t, d), Vector3(-h, t, front), Vector3(-h, 0.0, front)],
		[dark, dark, mouth, mouth]
	)
	_quad(
		st,
		[Vector3(h, 0.0, front), Vector3(h, t, front), Vector3(h, t, d), Vector3(h, 0.0, d)],
		[mouth, mouth, dark, dark]
	)
	_quad(
		st,
		[Vector3(-h, 0.0, d), Vector3(h, 0.0, d), Vector3(h, t, d), Vector3(-h, t, d)],
		[dark, dark, dark, dark]
	)
	var floor_y := 0.04
	var floor_mouth := _style.top_dark.darkened(0.5)
	_quad(
		st,
		[
			Vector3(-h, floor_y, d),
			Vector3(h, floor_y, d),
			Vector3(h, floor_y, front),
			Vector3(-h, floor_y, front)
		],
		[dark, dark, floor_mouth, floor_mouth]
	)
	if spec.world_id == "o2":
		_stars(st)
	return st.commit()


## 奥の明かり（奥の壁の前のやわらかい楕円と、床の照り返し）。
func _glow_mesh(strength: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var glow := GLOW.get(spec.world_id, Color.WHITE) as Color
	var center := Vector3(0.0, 1.2, _depth() - 0.04)
	var rim := Color(glow, 0.0)
	var core := Color(glow, 0.5 * strength)
	var steps := 18
	for i in steps:
		var a0 := TAU * float(i) / steps
		var a1 := TAU * float(i + 1) / steps
		var p0 := center + Vector3(cos(a0) * 1.25, sin(a0) * 1.05, 0.0)
		var p1 := center + Vector3(cos(a1) * 1.25, sin(a1) * 1.05, 0.0)
		st.set_color(core)
		st.add_vertex(center)
		st.set_color(rim)
		st.add_vertex(p1)
		st.set_color(rim)
		st.add_vertex(p0)
	# 床の照り返し（奥から口へ薄れる）
	var y := 0.06
	var h := _half() - 0.2
	_quad(
		st,
		[
			Vector3(-h, y, _depth() - 0.1),
			Vector3(h, y, _depth() - 0.1),
			Vector3(h, y, 0.9),
			Vector3(-h, y, 0.9)
		],
		[Color(glow, 0.3 * strength), Color(glow, 0.3 * strength), rim, rim]
	)
	return st.commit()


## 口のまわりの縁石（面に半分埋まった丸い石）と、ワールドらしい飾り。
func _trim_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(spec.world_id)
	var stone := _style.rock.lerp(_style.strata[0], 0.4)
	var outline := _arch_points(9)
	if spec.world_id in ["w5", "w6", "w7", "w8"]:
		outline.clear()  # 縁石の代わりに、下の専用のふちどり
	for p in outline:
		var size := Vector3(rng.randf_range(0.5, 0.7), rng.randf_range(0.42, 0.6), 0.34)
		if spec.world_id == "w2":
			size.y *= 1.6  # 砂岩の割れ目: 縦に長い石
		var tint := stone.darkened(rng.randf_range(0.0, 0.18))
		_rock(st, p + Vector3(0.0, 0.0, -0.04), size, tint, rng.randf() * 0.6 - 0.3)
	match spec.world_id:
		"w1":
			_fringe(st, Color("#7fb85a"), Color("#ffe58a"), rng)
		"w3":
			_fringe(st, Color("#7aa568"), Color("#f7efe4"), rng)
		"w4":
			_roots(st, Color("#6b4a2e"), rng)
			_slime(st, rng)
		"w5":
			_gate(st, rng)
		"w6":
			_shards(st, [Color("#1f63b8"), Color("#4aa3ea"), Color("#c9efff")], 1.25, rng)
			_icicles(st, Color("#a6e2ff"), rng)
		"w7":
			_shards(st, [Color("#241f28"), Color("#332c36"), Color("#453c47")], 1.0, rng)
			_lava_seams(st, rng)
		"w8":
			_colonnade(st)
		"o1":
			_pipes(st, Color("#c9a24a"))
		"o3":
			_vines(st, Color("#5f9e4a"), rng)
	return st.commit()


## 口の輪郭（両わきの柱と上のまぐさ）に沿った点。
func _arch_points(count: int) -> PackedVector3Array:
	var points := PackedVector3Array()
	var h := HubPlan.MOUTH_WIDTH * 0.5 + 0.12
	var top := float(HubPlan.MOUTH_HEIGHT) + 0.1
	for i in count:
		var f := float(i) / float(count - 1)
		if f < 0.3:
			points.append(Vector3(-h, lerpf(0.3, top, f / 0.3), 0.0))
		elif f > 0.7:
			points.append(Vector3(h, lerpf(top, 0.3, (f - 0.7) / 0.3), 0.0))
		else:
			points.append(Vector3(lerpf(-h, h, (f - 0.3) / 0.4), top, 0.0))
	return points


## 草原・浜・花の丘: まぐさの上の草と小さな花（まぐさから 0.25 m だけ垂れる）。
func _fringe(st: SurfaceTool, grass: Color, bloom: Color, rng: RandomNumberGenerator) -> void:
	var top := float(HubPlan.MOUTH_HEIGHT)
	for i in 14:
		var x := lerpf(-1.6, 1.6, float(i) / 13.0)
		var tip := Vector3(
			x + rng.randf_range(-0.08, 0.08), top - rng.randf_range(0.12, 0.25), -0.12
		)
		_blade(
			st, Vector3(x - 0.09, top + 0.05, -0.1), Vector3(x + 0.09, top + 0.05, -0.1), tip, grass
		)
		if i % 3 == 1:
			_rock(st, Vector3(x, top + 0.12, -0.16), Vector3(0.14, 0.12, 0.08), bloom, 0.0)


## 森: 口の上をまたぐ太い根（面に沿って 2 本）。
func _roots(st: SurfaceTool, bark: Color, rng: RandomNumberGenerator) -> void:
	for k in 2:
		var lift := 0.15 + 0.35 * k
		var prev := Vector3.ZERO
		for i in 9:
			var f := float(i) / 8.0
			var x := lerpf(-1.9, 1.9, f)
			var p := Vector3(x, float(HubPlan.MOUTH_HEIGHT) + lift + sin(f * PI) * 0.3, -0.1)
			if i > 0:
				_bar(st, prev, p, 0.11 - 0.03 * k, bark.darkened(rng.randf_range(0.0, 0.15)))
			prev = p


## 毒の沼の気配（W4 の後ろの方のステージ）: まぐさの片側から垂れる紫の粘りと、口の奥の床の紫の泡。
func _slime(st: SurfaceTool, rng: RandomNumberGenerator) -> void:
	var slime := Color("#7d4fa8")
	var top := float(HubPlan.MOUTH_HEIGHT)
	for i in 6:
		var x := 0.35 + 0.19 * i
		var length := rng.randf_range(0.2, 0.75)
		_bar(st, Vector3(x, top + 0.12, -0.1), Vector3(x, top - length, -0.1), 0.05, slime)
		_rock(
			st, Vector3(x, top - length, -0.1), Vector3(0.17, 0.2, 0.15), slime.lightened(0.12), 0.0
		)
	for i in 9:
		var size := rng.randf_range(0.14, 0.4)
		var at := Vector3(rng.randf_range(-1.1, 1.1), 0.06, rng.randf_range(2.1, 2.7))
		_rock(
			st,
			at,
			Vector3(size, size * 0.8, size),
			slime.lightened(rng.randf_range(0.0, 0.25)),
			0.0
		)


## 札の城: 切石の門のふちと、上に引き上げた鉄の格子。
func _gate(st: SurfaceTool, rng: RandomNumberGenerator) -> void:
	var h := HubPlan.MOUTH_WIDTH * 0.5
	var top := float(HubPlan.MOUTH_HEIGHT)
	var stone := Color("#c3c5d2")
	for side: float in [-1.0, 1.0]:
		for i in 6:
			var wide := 0.3 if i % 2 == 0 else 0.21
			_block(
				st,
				Vector3(side * (h + wide - 0.02), 0.25 + 0.5 * i, -0.08),
				Vector3(wide, 0.23, 0.16),
				stone.darkened(rng.randf_range(0.0, 0.16))
			)
	for i in 9:
		var tall := 0.36 if i == 4 else 0.27
		_block(
			st,
			Vector3((i - 4) * 0.42, top + tall, -0.1),
			Vector3(0.19, tall, 0.18),
			stone.darkened(rng.randf_range(0.0, 0.16))
		)
	_block(st, Vector3(0.0, top + 0.42, -0.3), Vector3(0.12, 0.2, 0.04), Color("#e0b85a"))
	var iron := Color("#3a3d4a")
	for i in 7:
		var x := (i - 3) * 0.42
		_bar(st, Vector3(x, top, 0.12), Vector3(x, top - 0.38, 0.12), 0.045, iron)
		_blade(
			st,
			Vector3(x - 0.09, top - 0.36, 0.12),
			Vector3(x + 0.09, top - 0.36, 0.12),
			Vector3(x, top - 0.6, 0.12),
			iron
		)
	_bar(st, Vector3(-h, top - 0.2, 0.12), Vector3(h, top - 0.2, 0.12), 0.05, iron.lightened(0.1))


## 雪山・火の山: 口のまわりから外へとがる、角ばった氷（岩）のかけら。壁に沿い、0.35 m より前へは出ない。
func _shards(
	st: SurfaceTool, tones: Array[Color], reach: float, rng: RandomNumberGenerator
) -> void:
	for ring in 2:
		var outline := _arch_points(15 - ring * 2)
		for i in outline.size():
			var foot := outline[i]
			var out := Vector3(foot.x, foot.y - 1.2, 0.0).normalized()
			if absf(foot.x) > HubPlan.MOUTH_WIDTH * 0.5 and foot.y < 2.6:
				out = Vector3(signf(foot.x), 0.75, 0.0).normalized()
			var side := out.cross(Vector3.BACK)
			var wide := rng.randf_range(0.18, 0.3)
			var long := reach * rng.randf_range(0.55, 1.0) * (1.0 - 0.35 * ring)
			var front := Vector3(0.0, 0.0, -0.2 - 0.14 * ring)
			var tone := tones[rng.randi() % 2]
			var a := foot - out * 0.1 - side * wide
			var b := foot - out * 0.1 + side * wide
			var tip := foot + out * long
			_facet(st, a, foot + front, tip, tone)
			_facet(st, foot + front, b, tip, tone.lerp(tones[2], 0.35 + 0.3 * ring))


## 火の山: 口から山はだへ走る溶岩の割れ目（枝分かれする細い光の筋。面に沿う）。
func _lava_seams(st: SurfaceTool, rng: RandomNumberGenerator) -> void:
	var hot := Color("#ffb03a")
	var ember := Color("#e2421c")
	for k in 7:
		var a := lerpf(-0.15, PI + 0.15, float(k) / 6.0)
		var at := Vector3(cos(a) * 1.75, clampf(1.6 + sin(a) * 1.75, 0.3, 3.2), -0.17)
		var steps := 4 if k in [1, 2, 4, 5] else 3
		for i in steps:
			var turn := a + rng.randf_range(-0.7, 0.7)
			var next := (
				at + Vector3(cos(turn), maxf(sin(turn), -0.1), 0.0) * rng.randf_range(0.3, 0.5)
			)
			next.y = clampf(next.y, 0.15, HubPlan.MOUNTAIN_MIN - 0.25)
			var thin := 0.075 * (1.0 - 0.2 * i)
			_bar(st, at, next, thin + 0.035, ember)
			_bar(st, at + Vector3.FORWARD * 0.05, next + Vector3.FORWARD * 0.05, thin, hot)
			at = next


## 天空の宮殿: 口の両わきの白い柱と、金の台・頭・まぐさ。柱は壁に半分埋まる。
func _colonnade(st: SurfaceTool) -> void:
	var marble := Color("#fbf3e6")
	var gold := Color("#e6bf62")
	var h := HubPlan.MOUTH_WIDTH * 0.5 + 0.28
	var top := float(HubPlan.MOUTH_HEIGHT)
	for side: float in [-1.0, 1.0]:
		var x := side * h
		for i in 5:
			var turn := lerpf(0.3, PI - 0.3, float(i) / 4.0)
			var at := Vector3(x + cos(turn) * 0.2, 0.0, -sin(turn) * 0.2)
			var tone := marble.darkened(0.14 * absf(float(i) - 1.5) / 2.5)
			_bar(st, at + Vector3.UP * 0.2, at + Vector3.UP * (top - 0.1), 0.085, tone)
		_block(st, Vector3(x, 0.12, -0.08), Vector3(0.36, 0.12, 0.28), gold)
		_block(st, Vector3(x, top - 0.02, -0.08), Vector3(0.36, 0.12, 0.28), gold)
	_block(st, Vector3(0.0, top + 0.26, -0.1), Vector3(h + 0.42, 0.16, 0.22), marble)
	_block(st, Vector3(0.0, top + 0.46, -0.1), Vector3(h + 0.5, 0.06, 0.28), gold)


## 雪: まぐさから垂れる短いつらら（0.45 m まで）。
func _icicles(st: SurfaceTool, ice: Color, rng: RandomNumberGenerator) -> void:
	var top := float(HubPlan.MOUTH_HEIGHT)
	for i in 11:
		var x := lerpf(-1.35, 1.35, float(i) / 10.0)
		var length := rng.randf_range(0.18, 0.45)
		var w := 0.06
		_blade(
			st,
			Vector3(x - w, top, -0.05),
			Vector3(x + w, top, -0.05),
			Vector3(x, top - length, -0.08),
			ice
		)
		_blade(
			st,
			Vector3(x, top, -0.12),
			Vector3(x, top, 0.02),
			Vector3(x, top - length, -0.08),
			ice.darkened(0.08)
		)


## からくり: 口の縁をふちどる真鍮の管（両わきとまぐさ）と、継ぎ目の輪。
func _pipes(st: SurfaceTool, brass: Color) -> void:
	var h := HubPlan.MOUTH_WIDTH * 0.5 + 0.3
	var top := float(HubPlan.MOUTH_HEIGHT) + 0.3
	var corners: Array[Vector3] = [
		Vector3(-h, 0.0, -0.12),
		Vector3(-h, top, -0.12),
		Vector3(h, top, -0.12),
		Vector3(h, 0.0, -0.12)
	]
	for i in range(1, corners.size()):
		_bar(st, corners[i - 1], corners[i], 0.11, brass)
	for p in corners:
		_rock(
			st,
			p + Vector3(0.0, 0.0 if p.y > 0.0 else 0.5, -0.02),
			Vector3(0.2, 0.2, 0.2),
			brass.darkened(0.2),
			0.0
		)


## 温室: まぐさから両わきに垂れるつる（口の端だけ。真ん中は通る）。
func _vines(st: SurfaceTool, leaf: Color, rng: RandomNumberGenerator) -> void:
	var top := float(HubPlan.MOUTH_HEIGHT)
	for side: float in [-1.0, 1.0]:
		for k in 3:
			var x := side * (1.15 + 0.12 * k)
			var length := rng.randf_range(0.9, 1.7)
			_bar(
				st,
				Vector3(x, top + 0.1, -0.08),
				Vector3(x + side * 0.05, top - length, -0.1),
				0.035,
				leaf
			)
			for j in 4:
				var y := top - length * (float(j) + 0.5) / 4.0
				_rock(
					st,
					Vector3(x + side * 0.05, y, -0.12),
					Vector3(0.12, 0.08, 0.05),
					leaf.lightened(0.15),
					0.0
				)


## 夜: 内張りの天井と壁の小さな星（明るい点）。
func _stars(st: SurfaceTool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var star := Color("#fff6c8")
	for i in 22:
		var z := rng.randf_range(0.6, _depth() - 0.2)
		var x := rng.randf_range(-_half() + 0.15, _half() - 0.15)
		var y := _top() - 0.02
		var s := rng.randf_range(0.03, 0.06)
		_quad(
			st,
			[
				Vector3(x - s, y, z - s),
				Vector3(x + s, y, z - s),
				Vector3(x + s, y, z + s),
				Vector3(x - s, y, z + s)
			],
			[star, star, star, star]
		)


# --- 小さな形 ------------------------------------------------------------------------


## 四角（両面を描く材質なので、向きは問わない）。
static func _quad(st: SurfaceTool, p: Array, c: Array) -> void:
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_color(c[i] as Color)
		st.add_vertex(p[i] as Vector3)


static func _blade(st: SurfaceTool, a: Vector3, b: Vector3, tip: Vector3, color: Color) -> void:
	for p: Vector3 in [a, b, tip, b, a, tip]:
		st.set_color(color)
		st.add_vertex(p)


## 1 枚の三角（両面を描く材質）。
static func _facet(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	for p: Vector3 in [a, b, c]:
		st.set_color(color)
		st.add_vertex(p)


## 四角い石（half は中心からの半分の大きさ）。上と前を明るく、わきを暗く塗る。
static func _block(st: SurfaceTool, at: Vector3, half: Vector3, color: Color) -> void:
	for axis in 3:
		for sign: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = sign * half[axis]
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = half[(axis + 1) % 3]
			var v := Vector3.ZERO
			v[(axis + 2) % 3] = half[(axis + 2) % 3]
			var tone := color
			if axis == 0:
				tone = color.darkened(0.18)
			elif axis == 1:
				tone = color.lightened(0.15) if sign > 0.0 else color.darkened(0.3)
			var m := at + n
			_quad_one(st, [m - u - v, m + u - v, m + u + v, m - u + v], tone)


## 太さ r の四角い棒（a から b）。
static func _bar(st: SurfaceTool, a: Vector3, b: Vector3, r: float, color: Color) -> void:
	var along := (b - a).normalized()
	var side := along.cross(Vector3.BACK).normalized()
	if side.length() < 0.1:
		side = Vector3.RIGHT
	var up := side.cross(along).normalized()
	var ring: Array[Vector3] = [
		side * r + up * r, -side * r + up * r, -side * r - up * r, side * r - up * r
	]
	for i in 4:
		var j := (i + 1) % 4
		var shade := color.darkened(0.1 * float(i % 2))
		_quad_one(st, [a + ring[i], a + ring[j], b + ring[j], b + ring[i]], shade)


static func _quad_one(st: SurfaceTool, p: Array, color: Color) -> void:
	for i: int in [0, 2, 1, 0, 3, 2]:
		st.set_color(color)
		st.add_vertex(p[i] as Vector3)


## 丸みのある石（低い多角形の球を押しつぶした形。上ほど明るい色を頂点に焼き込む）。
static func _rock(st: SurfaceTool, at: Vector3, size: Vector3, color: Color, spin: float) -> void:
	var basis := Basis(Vector3.UP, spin) * Basis.from_scale(size * 0.5)
	var rings := 4
	var segments := 7
	for i in rings:
		for j in segments:
			var quad: Array[Vector3] = [
				_sphere_point(i, j, rings, segments),
				_sphere_point(i, j + 1, rings, segments),
				_sphere_point(i + 1, j + 1, rings, segments),
				_sphere_point(i + 1, j, rings, segments),
			]
			for k: int in [0, 2, 1, 0, 3, 2]:
				var n := quad[k]
				st.set_color(
					color.lightened(0.12 * n.y) if n.y > 0.0 else color.darkened(-0.2 * n.y)
				)
				st.add_vertex(at + basis * n)


static func _sphere_point(i: int, j: int, rings: int, segments: int) -> Vector3:
	var lat := PI * float(i) / float(rings) - PI * 0.5
	var lon := TAU * float(j) / float(segments)
	return Vector3(cos(lat) * cos(lon), sin(lat), cos(lat) * sin(lon))


static func _unshaded(transparent: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if transparent:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat
