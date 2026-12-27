class_name TerrainMesher
extends RefCounted
## 地形のセルから、「当たり判定はブロックなのに、ブロックに見えない」自然な地形のメッシュをその場で作る
## （docs/adr/0024-natural-terrain-and-biomes.md。2026-12-02 本人「ちゃんと当たり判定があるブロックやけど
## ブロックじゃないやつみたいな感じにしてほしい」）。当たり判定・セル・台帳は何も変えない。見た目だけ。
## セルに能力を渡すとそのセルは動くブロックになって地形から抜けるので、Blender で作り置きせず実行時に作り直す。
##
## 作り方（どれもセルとまわり 1 マスと、変わらない土台だけで決まる。区画だけ作り直しても全部と同じ形になる）:
## - 外に出ている面だけを作る。外に出た角（凸）を半径 RADIUS で丸める（面の点 p を「角丸の箱」の表面へ写す）
## - 上面（草・砂・雪）は縁で少し外へはみ出す「かさ」にする（BiomeStyle.cap_overhang）。となりのセルと
##   はみ出しの量が違う境目は小さいほうにそろえて、すき間を作らない
## - どの頂点も、位置だけで決まるなめらかな揺らぎで少し動かす（上面のゆるい起伏・崖のでこぼこ）。同じ点は
##   どの面から作っても同じだけ動くので、つなぎ目は開かない。当たり判定は箱のまま（ずれは数 cm）
## - 色は頂点の色。上面は広いむらで混ぜ、側面は上から「上面の垂れ → 土 → 岩の層（高さで繰り返す）」。
##   入り組んだ角・壁の足もとは暗く（頂点の陰）、丸めた縁の上は明るく。2 色の市松はやめた（マスの目は
##   起伏と陰でうっすら分かる程度。狙うときは照準の枠と範囲の表示がはっきり示す）
## - 外に面した縁（下が空いている所）に、垂れた根と小石を足す（BiomeStyle.edge_detail）
## - 島の地面の下の土台の底は、平らな板ではなく、島の縁から離れるほど深くすぼまる岩の底にする
##   （浮かぶ島に見せる。深さは組み立てるときに一度だけ計算する。TerrainGrid.under_depth）
## - 色と形の値はセルごとに BiomeStyle から引く（Context.style_at。広場の地方・ステージのワールドで変わる）
## - 動かせない縁のセル（fixed）は、はみ出しの無い暗い岩（能力を渡せないと見て分かる）

const RADIUS: float = 0.27
## 位置だけで決まる揺らぎの大きさ（m）。横と縦。
const JITTER_SIDE: float = 0.095
const JITTER_UP: float = 0.025
## 崖の岩の層の出っ張り（m）。横向きの頂点を、層の高さに合わせて外へ出し入れする（崖を段々の岩に見せる）。
const LEDGE_OUT: float = 0.1
const LEDGE_IN: float = 0.07
## 崖の面のゆるいうねり（m。内側へ寄せる）。上の草のかさの下がえぐれて、まっすぐな壁に見せない。
const MEANDER: float = 0.17
## 頂点の陰（docs/adr/0022）の 4 段階の明るさ。
const AO_LEVELS: Array[float] = [0.64, 0.76, 0.88, 1.0]
## 丸めた縁の上向きの部分を明るくする量。
const EDGE_LIGHT: float = 0.1
## 島の底のすぼまり: 縁からのマスの数 d に対して、深さ TAPER × d^TAPER_POWER（最大 TAPER_MAX）。
const TAPER: float = 1.25
const TAPER_POWER: float = 0.85
const TAPER_MAX: float = 13.0
## 根と小石を足す縁の、下の空きの高さ（下のとなりが空いているときだけ）。
const ROOT_LENGTH := Vector2(0.3, 0.85)
## 巨木のセル（"wood"）の樹皮と、歩ける木肌（切り口・枝の上）の色。どのワールドでも木に見えるように共通。
const LEAF_DARK := Color(0.26, 0.47, 0.22)
const LEAF_LIGHT := Color(0.45, 0.66, 0.3)
const BARK_DARK := Color("#54392a")
const BARK_LIGHT := Color("#8a6446")
const WOOD_DARK := Color("#a57a4d")
const WOOD_LIGHT := Color("#c99f6b")
## 組んで作った床と壁。2 マスごとの継ぎ目のある板張り・石張りに見せる。
## 真ちゅう・鉄・ほうろう・差し色・炉の火 = からくり工房（色は面ごとに ClockworkStyles）、月の石・藍の瓦・船板 = 星の夜のさかさの塔と船。
const METALS: Dictionary[String, Array] = {
	"brass": [Color("#a77f3f"), Color("#dcb566"), Color("#5e4626")],
	"enamel": [Color("#d6cbb2"), Color("#f4ebd7"), Color("#9c8f77")],
	"iron": [Color("#4b5563"), Color("#7d8996"), Color("#272d36")],
	"trim": [Color("#8a5a45"), Color("#c08d70"), Color("#4c2f26")],
	"ember": [Color("#7a3a26"), Color("#b0603a"), Color("#4a2018")],
	"moon": [Color("#b9b6cf"), Color("#f1ecff"), Color("#6a6790")],
	"plank": [Color("#8d6f58"), Color("#dcbd96"), Color("#4c3a3c")],
	"nightslate": [Color("#39407c"), Color("#6f7cc8"), Color("#232757")],
}
## 継ぎ目の幅（マスの割合）。
const SEAM: float = 0.07

const NORMALS: Array[Vector3i] = [
	Vector3i(1, 0, 0),
	Vector3i(-1, 0, 0),
	Vector3i(0, 1, 0),
	Vector3i(0, 0, 1),
	Vector3i(0, 0, -1),
]
## 土台の横の面（底は _add_underside が作る）。
const BASE_NORMALS: Array[Vector3i] = [
	Vector3i(1, 0, 0),
	Vector3i(-1, 0, 0),
	Vector3i(0, 0, 1),
	Vector3i(0, 0, -1),
]
const SIDES: Array[Vector3i] = [
	Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)
]

static var _material: StandardMaterial3D
static var _pieces: Dictionary[String, ArrayMesh] = {}


## メッシュを作るときに引く情報（TerrainGrid が持つ）。
class Context:
	## 表のセル {Vector3i: 種類} と土台のマス {Vector3i: 土台の種類}
	var cells: Dictionary = {}
	var foundation: Dictionary = {}
	## 動かせない縁のセル {Vector3i: true}
	var fixed: Dictionary = {}
	## セル → BiomeStyle（無ければ草原）
	var style_at: Callable = Callable()
	## 土台の列 (x, z) → 縁からのマスの数（島の底のすぼまり）と、その列の土台の一番下の y
	var under_depth: Dictionary = {}
	var under_bottom: Dictionary = {}

	## 引いた値の覚え（同じセルを面ごと・となりごとに何度も引くので）。
	var _styles: Dictionary[Vector3i, BiomeStyle] = {}

	func style(cell: Vector3i) -> BiomeStyle:
		var found := _styles.get(cell) as BiomeStyle
		if found != null:
			return found
		found = Biome.style(Biome.Id.MEADOW)
		if style_at.is_valid():
			var picked: Variant = style_at.call(cell)
			if picked is BiomeStyle:
				found = picked
		_styles[cell] = found
		return found

	func solid(cell: Vector3i) -> bool:
		return cells.has(cell) or foundation.has(cell)


## 頂点を集める入れ物。
class Sink:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	func tri(
		a: Vector3, b: Vector3, c: Vector3, color_a: Color, color_b: Color, color_c: Color
	) -> void:
		var n := (b - a).cross(c - a)
		if n.length_squared() < 1e-10:
			return
		n = n.normalized()
		var base := verts.size()
		verts.append_array([a, c, b])  # Godot は時計回りが表
		normals.append_array([n, n, n])
		colors.append_array([color_a, color_c, color_b])
		indices.append_array([base, base + 1, base + 2])

	## 裏表の両方から見える三角形（垂れた根）。
	func tri2(
		a: Vector3, b: Vector3, c: Vector3, color_a: Color, color_b: Color, color_c: Color
	) -> void:
		tri(a, b, c, color_a, color_b, color_c)
		tri(a, c, b, color_a, color_c, color_b)


## 1 つの区画の表のセルと土台を、1 つのメッシュ（1 回の描画の呼び出し）にまとめて作る（TerrainGrid の区画）。
## surface: 面を作る表のセル、base: 面を作る土台のマス、floors: 上面を見せる土台のマス（上のセルが抜けた窪みの床）。
static func build_chunk(
	ctx: Context, floors: Array[Vector3i], surface: Array[Vector3i], base: Array[Vector3i]
) -> ArrayMesh:
	var sink := Sink.new()
	for cell in surface:
		for n in NORMALS:
			if ctx.solid(cell + n):
				continue
			_add_face(ctx, ctx.cells, cell, n, sink)
		# 洞くつの天井・張り出しの裏（岩の道の下をくぐるステージで、上の草が透けて見えないように）
		if not ctx.solid(cell + Vector3i.DOWN):
			_add_face(ctx, ctx.cells, cell, Vector3i.DOWN, sink)
		_add_edge_details(ctx, cell, sink)
	for cell in floors:
		_add_face(ctx, ctx.foundation, cell, Vector3i.UP, sink)
	for cell in base:
		for n in BASE_NORMALS:
			if ctx.foundation.has(cell + n):
				continue
			_add_face(ctx, ctx.foundation, cell, n, sink)
		if not ctx.foundation.has(cell + Vector3i.DOWN):
			_add_underside(ctx, cell, sink)
	return _to_mesh(sink)


## 大きさ size の、草をかぶった岩の柱（最小の角が原点）。style はそのワールドの色（無ければ草原）。
## skin があれば、全部をその種類（"iron" など）で作る。
static func build_box(size: Vector3i, style: BiomeStyle = null, skin := "") -> ArrayMesh:
	var ctx := Context.new()
	if style != null:
		ctx.style_at = func(_c: Vector3i) -> BiomeStyle: return style
	for x in size.x:
		for y in size.y:
			for z in size.z:
				var kind := "grass" if y == size.y - 1 else "rock"
				ctx.cells[Vector3i(x, y, z)] = kind if skin == "" else skin
	var surface: Array[Vector3i] = []
	surface.assign(ctx.cells.keys())
	return build_chunk(ctx, [], surface, [])


## 動くブロックになった地形のセルの見た目（その地形のひとかたまり。草の「かさ」をかぶった土、岩なら岩）。
## 原点がかたまりの中心。種類と見た目の値ごとに 1 つ作って使い回す。
static func build_piece(kind: String, style: BiomeStyle, fixed: bool = false) -> ArrayMesh:
	var key := "%s|%d|%s" % [kind, style.get_instance_id(), fixed]
	if _pieces.has(key):
		return _pieces[key]
	var ctx := Context.new()
	ctx.cells = {Vector3i.ZERO: kind}
	if fixed:
		ctx.fixed = {Vector3i.ZERO: true}
	ctx.style_at = func(_c: Vector3i) -> BiomeStyle: return style
	var sink := Sink.new()
	for n: Vector3i in NORMALS + [Vector3i.DOWN]:
		_add_face(ctx, ctx.cells, Vector3i.ZERO, n, sink)
	for i in sink.verts.size():
		sink.verts[i] -= Vector3.ONE * 0.5
	var mesh := _to_mesh(sink)
	_pieces[key] = mesh
	return mesh


## 地形のメッシュはどれも同じマテリアルを使う（同じマテリアルの続け描きが効くように）。頂点の色に、
## 世界の座標で貼る細かいむらのテクスチャ（三方向から投影）を掛けて、平らな塗りに見せない。
static func material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true  # 色は sRGB で書いている（無いと白っぽく飛ぶ）
		_material.roughness = 0.92
		# 角の継ぎ目から明るい空が透けないよう、岩肌の内側にも色を付ける。
		_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		var noise := FastNoiseLite.new()
		noise.seed = 20261202
		noise.frequency = 0.045
		noise.fractal_octaves = 3
		var ramp := Gradient.new()
		ramp.set_color(0, Color(0.86, 0.86, 0.86))
		ramp.set_color(1, Color(1.0, 1.0, 1.0))
		var grain := NoiseTexture2D.new()
		grain.width = 128
		grain.height = 128
		grain.seamless = true
		grain.noise = noise
		grain.color_ramp = ramp
		_material.albedo_texture = grain
		_material.uv1_triplanar = true
		_material.uv1_world_triplanar = true
		_material.uv1_scale = Vector3.ONE * 0.6
	return _material


static func _to_mesh(sink: Sink) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if sink.verts.is_empty():
		return mesh
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = sink.verts
	arrays[Mesh.ARRAY_NORMAL] = sink.normals
	arrays[Mesh.ARRAY_COLOR] = sink.colors
	arrays[Mesh.ARRAY_INDEX] = sink.indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material())
	return mesh


## kinds は面の色の種類を引くマス（表のセルか土台）。
static func _add_face(
	ctx: Context, kinds: Dictionary, cell: Vector3i, n: Vector3i, sink: Sink
) -> void:
	if BrickMesher.KINDS.has(String(kinds[cell])):
		BrickMesher.add_face(ctx, cell, n, String(kinds[cell]), sink)
		return
	if GlassMesher.KINDS.has(String(kinds[cell])):
		GlassMesher.add_face(ctx, cell, n, String(kinds[cell]), sink)
		return
	# 面の上の2軸（正の向き）。x 向きの面は z と y、y 向きは x と z、z 向きは x と y
	var u := Vector3i(0, 0, 1) if n.x != 0 else Vector3i(1, 0, 0)
	var v := Vector3i(0, 0, 1) if n.y != 0 else Vector3i(0, 1, 0)
	var origin := Vector3(cell) + (Vector3(n) if n.x + n.y + n.z > 0 else Vector3.ZERO)
	var low_u := not ctx.solid(cell - u)
	var high_u := not ctx.solid(cell + u)
	var low_v := not ctx.solid(cell - v)
	var high_v := not ctx.solid(cell + v)
	# 土台の一番下の横の面は、下の縁を丸めず揺らさない（島の底の縁とすき間なくつなぐ）
	var bottom_row := (
		is_same(kinds, ctx.foundation) and n.y == 0 and not ctx.foundation.has(cell - v)
	)
	if bottom_row:
		low_v = false
	# 土台の横（島の縁の壁）は数が多いので、縦の真ん中 1 本だけ（表の崖は 3 等分）
	var side := n.y == 0
	var is_base := is_same(kinds, ctx.foundation)
	var a_list := _samples(low_u, high_u, false, side and not is_base)
	var b_list := _samples(low_v, high_v, side and not is_base, side)
	var nf := Vector3(n)
	var kind := String(kinds[cell])
	var metal := METALS.has(kind)
	if metal:
		a_list = _seamed(a_list)
		b_list = _seamed(b_list)
	var style := ctx.style(cell)
	var fixed := ctx.fixed.has(cell)
	var top := float(cell.y + 1)
	var open_top := not ctx.solid(cell + Vector3i.UP)
	var has_below := ctx.cells.has(cell + Vector3i.DOWN)
	var cap := _cap(kind, style, fixed) if open_top else 0.0
	# となりと「かさ」の量が違う境目は、小さいほうにそろえる（すき間を作らない）
	# となりのかさの量は、丸める縁がある面だけで要る（広場の上面の大半は丸めない内側の面）
	var rounded := low_u or high_u or low_v or high_v
	var cap_low_u := _edge_cap(ctx, cell - u, cap) if cap > 0.0 and rounded else cap
	var cap_high_u := _edge_cap(ctx, cell + u, cap) if cap > 0.0 and rounded else cap
	var cap_low_v := _edge_cap(ctx, cell - v, cap) if cap > 0.0 and rounded else cap
	var cap_high_v := _edge_cap(ctx, cell + v, cap) if cap > 0.0 and rounded else cap
	var ao := _face_ao(ctx, cell, n, u, v)
	# 横の面の層の出っ張りは、入り組んだ角（となりの面と直角に接する辺）では 0 にする（すき間を作らない）
	# 層の出っ張りは横の面だけ（上面の頂点は上を向いているので 0）
	var concave_low_u := side and ctx.solid(cell - u + n)
	var concave_high_u := side and ctx.solid(cell + u + n)
	var concave_low_v := side and ctx.solid(cell - v + n)
	var concave_high_v := side and ctx.solid(cell + v + n)
	# 上から見て L 字になる入り隅。隣の壁と草地が交わる点は、丸める前の位置で共有する。
	var join_left := concave_low_u and not low_u
	var join_right := concave_high_u and not high_u
	var base := sink.verts.size()
	for b in b_list:
		for a in a_list:
			var p := origin + Vector3(u) * a + Vector3(v) * b
			var c := p - nf * RADIUS
			if low_u and a < RADIUS:
				c += Vector3(u) * (RADIUS - a)
			if high_u and a > 1.0 - RADIUS:
				c -= Vector3(u) * (a - (1.0 - RADIUS))
			if low_v and b < RADIUS:
				c += Vector3(v) * (RADIUS - b)
			if high_v and b > 1.0 - RADIUS:
				c -= Vector3(v) * (b - (1.0 - RADIUS))
			var out := (p - c).normalized()
			var q := c + out * RADIUS
			var cap_here := cap
			if side and high_v and b > 1.0 - RADIUS:
				if (a == 0.0 and join_left) or (a == 1.0 and join_right):
					q = p
					cap_here = 0.0
					out = nf.lerp(Vector3.UP, (b - 1.0 + RADIUS) / RADIUS).normalized()
			elif n.y > 0 and rounded and out.y < 0.999:
				if _inner_rim(ctx, cell, u, v, a, b) or _inner_rim(ctx, cell, v, u, b, a):
					q = p
					out = Vector3.UP
			# 揺らぎは丸めた点だけで決める（どの面から作っても同じ点は同じだけ動く）。重いので 1 頂点 3 回だけ
			var wv := _waves(q)
			if a <= 0.0:
				cap_here = minf(cap_here, cap_low_u)
			elif a >= 1.0:
				cap_here = minf(cap_here, cap_high_u)
			if b <= 0.0:
				cap_here = minf(cap_here, cap_low_v)
			elif b >= 1.0:
				cap_here = minf(cap_here, cap_high_v)
			if cap_here > 0.0 and out.y > 0.0 and out.y < 0.999:
				# 丸めた上の縁を外へふくらませる（草のかさ）。量は場所でゆっくり変える
				var flat := Vector3(out.x, 0.0, out.z).normalized()
				var bulge := 4.0 * out.y * (1.0 - out.y)
				q += flat * cap_here * bulge * (0.7 + 0.6 * wv.x)
			# 機械の板は揺らさない（まっすぐな継ぎ目に見せる）
			if not metal and not (bottom_row and b <= 0.0):
				var relief := 1.0 - clampf(out.y * 2.0, 0.0, 1.0)
				if (a <= 0.0 and concave_low_u) or (a >= 1.0 and concave_high_u):
					relief = 0.0
				if (b <= 0.0 and concave_low_v) or (b >= 1.0 and concave_high_v):
					relief = 0.0
				if relief > 0.0:
					q += Vector3(out.x, 0.0, out.z) * _ledge(q, style, wv) * relief
				# 上を向いた所は横に動かしすぎない（歩ける縁が当たり判定の縁から離れないように）
				var spread := JITTER_SIDE * (1.0 - 0.6 * out.y)
				q += Vector3(wv.x * spread, wv.x * wv.y * JITTER_UP * 2.0, wv.y * spread)
				# 数マスにまたがるうねりを足す。上面・側面で同じ位置は同じ量だけ動かす。
				q.x += 0.085 * sin(q.z * 0.92 + q.x * 0.28)
				q.z += 0.085 * sin(q.x * 1.05 - q.z * 0.32)
			# 入り隅の上下の面で頂点の分割数が違うので、壁の下端を地中へ少し延ばす。
			if side and b <= 0.0 and concave_low_v and not bottom_row:
				q.y -= 0.09
			sink.verts.append(q)
			sink.normals.append(out)
			var color := (
				_metal_color(style.metals.get(kind, METALS[kind]), cell, n, u, v, Vector2(a, b))
				if metal
				else _color(has_below, kind, style, fixed, n, q, wv, p.y, top, out, open_top)
			)
			sink.colors.append(_shade(color, nf, out, ao, a, b))
	var w := a_list.size()
	# 側面だけが持つ中央の頂点を、上面と接する辺では両端を結ぶ直線に戻す。
	# 起伏を掛けた後でそろえることで、異なる分割数の境界から空が見えない。
	if side and not is_base and high_v:
		var center := a_list.find(0.5)
		var mid := base + (b_list.size() - 1) * w + center
		var fraction := inverse_lerp(a_list[center - 1], a_list[center + 1], 0.5)
		sink.verts[mid] = sink.verts[mid - 1].lerp(sink.verts[mid + 1], fraction)
	for j in b_list.size() - 1:
		for i in w - 1:
			var i0 := base + j * w + i
			var tri := [i0, i0 + 1, i0 + w + 1, i0, i0 + w + 1, i0 + w]
			var p0 := sink.verts[tri[0]]
			var face_normal := (sink.verts[tri[1]] - p0).cross(sink.verts[tri[2]] - p0)
			if face_normal.dot(nf) > 0.0:  # Godot は時計回りが表
				tri = [i0, i0 + w + 1, i0 + 1, i0, i0 + w, i0 + w + 1]
			for k: int in tri:
				sink.indices.append(k)


## 丸めた縁の端が、隣の平らな上面に突き当たるか。
static func _inner_rim(
	ctx: Context, cell: Vector3i, u: Vector3i, v: Vector3i, a: float, b: float
) -> bool:
	if a != 0.0 and a != 1.0:
		return false
	var across := cell - u if a == 0.0 else cell + u
	if not ctx.solid(across):
		return false
	return (b < RADIUS and ctx.solid(across - v)) or (b > 1.0 - RADIUS and ctx.solid(across + v))


## 面の上の分割位置（0〜1）。丸める辺の側を細かくする。側面は横に真ん中を 1 本（mid）、縦（tall）は 3 等分
## （崖のでこぼこと岩の層の段を細かく見せる）。上面は分けない（広場の頂点の数の大半が上面なので）。
static func _samples(low: bool, high: bool, tall: bool, mid: bool) -> PackedFloat32Array:
	var list := PackedFloat32Array([0.0])
	if low:
		list.append_array([RADIUS / 3.0, RADIUS * 2.0 / 3.0, RADIUS])
	if tall:
		list.append_array([0.33, 0.67])
	elif mid:
		list.append(0.5)
	if high:
		list.append_array([1.0 - RADIUS, 1.0 - RADIUS * 2.0 / 3.0, 1.0 - RADIUS / 3.0])
	list.append(1.0)
	return list


## 板の継ぎ目を描くために、辺のすぐ内側にも分割を足す。
static func _seamed(list: PackedFloat32Array) -> PackedFloat32Array:
	var result := list.duplicate()
	if result[1] > SEAM:
		result.insert(1, SEAM)
	if result[result.size() - 2] < 1.0 - SEAM:
		result.insert(result.size() - 1, 1.0 - SEAM)
	return result


## そのセルの上面の「かさ」の量（m）。上面が草・雪・砂の種類のときだけ。岩・動かせない縁・土台は 0。
static func _cap(kind: String, style: BiomeStyle, fixed: bool) -> float:
	if fixed:
		return 0.0
	match kind:
		"grass", "leaf":
			return style.cap_overhang
		"sand":
			return style.cap_overhang * 0.5
	return 0.0


static func _edge_cap(ctx: Context, neighbor: Vector3i, cap: float) -> float:
	if not ctx.cells.has(neighbor):
		return cap
	if ctx.solid(neighbor + Vector3i.UP):
		return 0.0
	var other := _cap(String(ctx.cells[neighbor]), ctx.style(neighbor), ctx.fixed.has(neighbor))
	return minf(cap, other)


## 崖の層の出っ張り（m。正なら外へ）。層の厚さごとに、上が出て下が引っこむ段になる。
static func _ledge(q: Vector3, style: BiomeStyle, wv: Vector3) -> float:
	var t := q.y / maxf(style.strata_height, 0.05) + wv.z * 0.35
	var f := t - floorf(t)
	var step := lerpf(-LEDGE_IN, LEDGE_OUT, smoothstep(0.0, 0.85, f)) * (0.75 + 0.5 * wv.y)
	var meander := (0.5 + 0.5 * wv.z) * MEANDER
	return step - meander


## 1 つの頂点の揺らぎ: (細かい 1, 細かい 2, ゆるい)。どれも位置だけで決まる。
static func _waves(q: Vector3) -> Vector3:
	return Vector3(
		_wave(q),
		_wave(Vector3(q.z, q.x, q.y) * 1.13 + Vector3(4.1, 2.3, 7.7)),
		_wave(Vector3(q.x, q.y * 0.6, q.z) * 0.4 + Vector3(1.7, 0.0, 3.1))
	)


## 位置だけで決まる、なめらかな揺らぎ（-1〜1 くらい）。
static func _wave(q: Vector3) -> float:
	return (
		sin(q.x * 1.31 + q.z * 0.77 + sin(q.y * 1.9 + q.z * 0.6)) * 0.6
		+ sin(q.x * 3.7 - q.z * 2.9 + q.y * 2.3) * 0.4
	)


static func _jitter(q: Vector3) -> Vector3:
	return Vector3(
		_wave(q) * JITTER_SIDE,
		_wave(Vector3(q.z, q.x, q.y) * 1.13 + Vector3(4.1, 2.3, 7.7)) * JITTER_UP,
		_wave(Vector3(q.y, q.z, q.x) * 0.91 + Vector3(9.3, 5.1, 1.7)) * JITTER_SIDE
	)


static func _color(
	has_below: bool,
	kind: String,
	style: BiomeStyle,
	fixed: bool,
	n: Vector3i,
	q: Vector3,
	wv: Vector3,
	y: float,
	top: float,
	out: Vector3,
	open_top: bool
) -> Color:
	var fine := 0.5 + 0.5 * wv.y
	if fixed:
		return style.fixed_rock.lerp(style.fixed_rock.darkened(0.12), fine)
	if kind.length() > 5 and kind.unicode_at(4) == 95:  # "base_…"
		return _base_color(kind, style, q, wv, n)
	match kind:
		"wood":
			return _wood_color(n, q, wv, out)
		"leaf":
			# 葉の茂み: どの面も葉の色（砂浜の世界でも緑）。下ほど暗い
			var leaf := LEAF_DARK.lerp(LEAF_LIGHT, fine)
			return leaf.darkened(0.05 if n.y > 0 else (0.18 if n.y == 0 else 0.34))
		"ice":
			return style.ice.lerp(style.ice.lightened(0.25), fine * 0.5)
		"sand":
			if n.y > 0 or out.y > 0.45:
				return style.sand.lerp(style.sand.lightened(0.12), fine)
			return style.sand.darkened(0.1).lerp(style.soil, 0.25)
		"grass":
			var lip := style.cap_lip * (0.75 + 0.5 * fine)
			if open_top and (n.y > 0 or out.y > 0.45 or y > top - lip):
				var broad := (
					0.32 * sin(q.x * 0.21 + cos(q.z * 0.17) * 1.7 + q.z * 0.11)
					+ 0.18 * sin(q.x * 0.63 - q.z * 0.52 + sin(q.z * 0.4) * 2.0)
				)
				var cap_color := style.top_color(
					0.5 + broad * style.top_variation * 1.6 + (fine - 0.5) * 0.25
				)
				return cap_color if n.y > 0 or out.y > 0.45 else cap_color.darkened(0.08)
			# 断面をマス単位で繰り返さず、連続した地層の上に表土をかぶせる。
			if style.id in [Biome.Id.MEADOW, Biome.Id.FOREST, Biome.Id.FLOWER, Biome.Id.GREENHOUSE]:
				var strata := style.strata_color(q.y + wv.z * 0.48)
				var band := 0.5 + 0.5 * sin(5.0 * q.y + wv.z * 2.1 + wv.x * 0.3)
				var rock := style.soil.lerp(strata, 0.25 + 0.33 * band).darkened(0.13)
				var shade := 0.28 * smoothstep(0.38, 0.82, y - top + 1.0) if open_top else 0.0
				return rock.darkened(shade)
			var depth := top - y
			if depth < lip + 0.14:
				return style.soil.darkened(0.28)  # かさの下の陰
			if depth < 0.75 or not has_below:
				return style.soil.lerp(style.strata_color(q.y + wv.z * 0.2), depth * 0.5)
			return style.strata_color(q.y + wv.z * 0.2)
	# 岩のセル: 上面は岩の色、側面は高さの層（崖・山に見せる）
	if n.y > 0 or out.y > 0.45:
		return style.rock.lerp(style.rock.lightened(0.1), fine)
	return style.strata_color(q.y + wv.z * 0.25).lerp(style.rock, 0.25)


## 巨木: 側面は縦に筋の入った樹皮、上面は年輪の見える明るい木肌、天井は暗い木肌。
static func _wood_color(n: Vector3i, q: Vector3, wv: Vector3, out: Vector3) -> Color:
	if n.y > 0 or out.y > 0.6:
		var ring := 0.5 + 0.5 * sin(Vector2(q.x, q.z).length() * 2.6 + wv.z * 0.8)
		return WOOD_DARK.lerp(WOOD_LIGHT, 0.25 + 0.6 * ring)
	if n.y < 0:
		return BARK_DARK.lerp(WOOD_DARK, 0.35 + 0.15 * wv.y)
	var along := q.z if n.x != 0 else q.x
	var ridge := 0.5 + 0.5 * sin(along * 6.7 + sin(q.y * 0.55 + along) * 0.9)
	return BARK_DARK.lerp(BARK_LIGHT, clampf(0.15 + 0.7 * ridge + 0.12 * wv.y, 0.0, 1.0))


## 真ちゅう・鉄: 2 マス四方の板ごとに少し明るさを変え、板の境目を暗い溝にする。横の面は暗め。
static func _metal_color(
	tones: Array, cell: Vector3i, n: Vector3i, u: Vector3i, v: Vector3i, at: Vector2
) -> Color:
	var along := cell.x * u.x + cell.z * u.z
	var across := cell.y * v.y + cell.z * v.z
	var on_seam := (
		(at.x < SEAM * 0.5 and posmod(along, 2) == 0)
		or (at.x > 1.0 - SEAM * 0.5 and posmod(along, 2) == 1)
		or (at.y < SEAM * 0.5 and posmod(across, 2) == 0)
		or (at.y > 1.0 - SEAM * 0.5 and posmod(across, 2) == 1)
	)
	if on_seam:
		return tones[2] as Color
	var panel := Vector3i(floori(along * 0.5), floori(across * 0.5), n.x + n.y * 2 + n.z * 3)
	var mix := 0.35 + 0.5 * _hash(panel + Vector3i(cell.y if n.y != 0 else 0, 3, 5))
	var tone := (tones[0] as Color).lerp(tones[1] as Color, mix + (0.25 if n.y > 0 else 0.0))
	return tone.darkened(0.0 if n.y > 0 else (0.16 if n.y == 0 else 0.4))


static func _base_color(
	kind: String, style: BiomeStyle, q: Vector3, wv: Vector3, n: Vector3i
) -> Color:
	var layer := style.strata_color(q.y + wv.z * 0.25)
	match kind:
		"base_dirt":
			return style.soil.darkened(0.06).lerp(layer, 0.45) if n.y <= 0 else style.soil
		"base_sand":
			return style.sand.darkened(0.12).lerp(layer, 0.3)
		"base_deep":
			return layer.darkened(0.08)
	return layer


## 面の4隅の陰の段階（0〜3）。順に (−u,−v) (+u,−v) (−u,+v) (+u,+v)。
static func _face_ao(
	ctx: Context, cell: Vector3i, n: Vector3i, u: Vector3i, v: Vector3i
) -> PackedFloat32Array:
	var front := cell + n
	var result := PackedFloat32Array()
	for sv: int in [-1, 1]:
		for su: int in [-1, 1]:
			var side_u := ctx.solid(front + u * su)
			var side_v := ctx.solid(front + v * sv)
			var corner := ctx.solid(front + u * su + v * sv)
			var level := 0 if side_u and side_v else 3 - int(side_u) - int(side_v) - int(corner)
			result.append(float(level))
	return result


## 頂点の色に、陰・縁の明るさ・セルごとの揺らぎを掛ける。
static func _shade(
	color: Color, nf: Vector3, out: Vector3, ao: PackedFloat32Array, a: float, b: float
) -> Color:
	var level := lerpf(lerpf(ao[0], ao[1], a), lerpf(ao[2], ao[3], a), b)
	var low := floori(level)
	var shade := lerpf(AO_LEVELS[clampi(low, 0, 3)], AO_LEVELS[clampi(low + 1, 0, 3)], level - low)
	var result := Color(color.r * shade, color.g * shade, color.b * shade)
	var bevel := clampf((1.0 - out.dot(nf)) * 2.5, 0.0, 1.0)
	if out.y > 0.2:
		result = result.lightened(EDGE_LIGHT * bevel * out.y)
	return result


## 外に面した縁（横のとなりも、その下も空き）に、垂れた根と小石を足す。上が空いているセルだけ。
static func _add_edge_details(ctx: Context, cell: Vector3i, sink: Sink) -> void:
	if ctx.solid(cell + Vector3i.UP) or ctx.fixed.has(cell):
		return
	if BrickMesher.KINDS.has(String(ctx.cells[cell])) or GlassMesher.KINDS.has(ctx.cells[cell]):
		return
	var style := ctx.style(cell)
	if style.edge_detail <= 0.0:
		return
	var kind := String(ctx.cells[cell])
	var cap := _cap(kind, style, false)
	for n in SIDES:
		if ctx.solid(cell + n) or ctx.solid(cell + n + Vector3i.DOWN):
			continue
		var roll := _hash(cell * 3 + n + Vector3i(11, 0, 7))
		if roll > style.edge_detail:
			continue
		var along := Vector3(absi(n.z), 0, absi(n.x))
		var face := Vector3(cell) + Vector3(0.5, 0.0, 0.5) + Vector3(n) * 0.5
		if cap > 0.0:
			var count := 2 + int(_hash(cell + n * 5) * 2.5)
			for k in count:
				var s := (
					(float(k) + 0.5) / count - 0.5 + (_hash(cell + Vector3i(k, 3, 1)) - 0.5) * 0.2
				)
				var length := lerpf(ROOT_LENGTH.x, ROOT_LENGTH.y, _hash(cell + Vector3i(k, 9, 4)))
				var at := face + along * s * 0.8 + Vector3(0, 1.0 - RADIUS * 0.6, 0)
				at += Vector3(n) * (cap + 0.02)
				at += _jitter(at)
				_add_root(sink, at, Vector3(n), along, length, style.root_color)
				if style.id == Biome.Id.MEADOW and kind == "grass":
					_add_leaves(sink, at, Vector3(n), along, length, style)
		if _hash(cell + n * 7 + Vector3i(2, 2, 2)) < 0.55:
			var s := (_hash(cell + n * 13) - 0.5) * 0.7
			var h := 0.2 + _hash(cell + n * 17) * 0.45
			# 半分より多くを崖に埋める（立てそうな出っ張りにしない。当たり判定の箱から 10 cm ほどしか出ない）
			var center := face + along * s + Vector3(0, h, 0) - Vector3(n) * 0.03
			var size := 0.08 + _hash(cell + n * 19) * 0.08
			var tint := style.pebble.lerp(style.strata_color(cell.y + h), 0.35)
			_add_pebble(sink, center, size, tint, cell + n)


## 垂れた根（細い三角形を 2 枚。裏表から見える）。根もとは「かさ」の下。
static func _add_root(
	sink: Sink, at: Vector3, out: Vector3, along: Vector3, length: float, color: Color
) -> void:
	var tip := at + Vector3(0, -length, 0) + out * 0.06 + along * (length * 0.15)
	var half := along * 0.035
	var dark := color.darkened(0.25)
	sink.tri2(at - half, at + half, tip, dark, dark, color.lightened(0.15))
	var side := out * 0.03
	sink.tri2(at - side, at + side, tip, dark, dark, color.lightened(0.15))


## 岩肌のつるに沿って左右交互に葉を開く。地形と同じメッシュにまとめる。
static func _add_leaves(
	sink: Sink, at: Vector3, out: Vector3, along: Vector3, length: float, style: BiomeStyle
) -> void:
	for i in 4:
		var t := 0.12 + 0.19 * i
		var stem := at + t * (Vector3.DOWN * length + out * 0.06 + along * length * 0.15)
		var side := along if i % 2 == 0 else -along
		var width := (0.24 - 0.032 * i) * (0.6 + length)
		var tip := stem + (side * 0.72 + Vector3.DOWN + out * 0.5) * width
		var mid := stem.lerp(tip, 0.42) + out * 0.05
		var across := (side + Vector3.UP * 0.6) * width * 0.44
		var green := style.top_dark.lerp(style.top_light, 0.6 - 0.12 * i)
		sink.tri2(stem, mid + across, tip, style.root_color, green, green.lightened(0.15))
		sink.tri2(stem, tip, mid - across, style.root_color, green, green.darkened(0.22))


## 小石（でこぼこの八面体。半分は崖に埋まる）。
static func _add_pebble(
	sink: Sink, center: Vector3, size: float, color: Color, seed: Vector3i
) -> void:
	var axes: Array[Vector3] = [
		Vector3(1, 0, 0),
		Vector3(-1, 0, 0),
		Vector3(0, 1, 0),
		Vector3(0, -1, 0),
		Vector3(0, 0, 1),
		Vector3(0, 0, -1),
	]
	var pts: Array[Vector3] = []
	for i in axes.size():
		var r := size * (0.75 + 0.5 * _hash(seed * (i + 2) + Vector3i(i, 1, 3)))
		pts.append(center + axes[i] * r * Vector3(1.2, 0.8, 1.2))
	var light := color.lightened(0.12)
	var dark := color.darkened(0.18)
	var faces := [
		[0, 2, 4], [4, 2, 1], [1, 2, 5], [5, 2, 0], [0, 4, 3], [4, 1, 3], [1, 5, 3], [5, 0, 3]
	]
	for f: Array in faces:
		var a: Vector3 = pts[f[0]]
		var b: Vector3 = pts[f[1]]
		var c: Vector3 = pts[f[2]]
		# 外向きになる順にそろえる
		if (b - a).cross(c - a).dot((a + b + c) / 3.0 - center) < 0.0:
			var t := b
			b = c
			c = t
		var top := light if f.has(2) else dark
		sink.tri(a, b, c, top, top, top)


## 島の底: 土台の一番下のマスの底を、縁から離れるほど深くすぼまる岩にする。角の深さはその角に接する
## 列（最大 4）で決まるので、となりの列の底とすき間なくつながる。島の縁の角は深さ 0（横の面の下とつながる）。
static func _add_underside(ctx: Context, cell: Vector3i, sink: Sink) -> void:
	var style := ctx.style(cell)
	var corners: Array[Vector3] = []
	for dz in 2:
		for dx in 2:
			corners.append(_under_corner(ctx, Vector2i(cell.x + dx, cell.z + dz), float(cell.y)))
	# 4 つの角を共有する 2 枚の三角形（広場では土台の列が数千あるので、頂点を少なくする）
	var c0 := corners[0]
	var c1 := corners[1]
	var c2 := corners[2]
	var c3 := corners[3]
	var normal := (c3 - c0).cross(c1 - c2).normalized()
	if normal.y > 0.0:
		normal = -normal
	var base := sink.verts.size()
	sink.verts.append_array([c0, c1, c2, c3])
	sink.normals.append_array([normal, normal, normal, normal])
	for c: Vector3 in [c0, c1, c2, c3]:
		sink.colors.append(_under_color(style, c))
	# 下から見て表（法線が下向き。Godot は時計回りが表）
	var order := [0, 1, 3, 0, 3, 2]
	var p0 := sink.verts[base]
	var test := (sink.verts[base + 1] - p0).cross(sink.verts[base + 3] - p0)
	if test.y < 0.0:
		order = [0, 3, 1, 0, 2, 3]
	for k: int in order:
		sink.indices.append(base + k)


static func _under_corner(ctx: Context, corner: Vector2i, fallback_y: float) -> Vector3:
	var depth := INF
	var bottom := INF
	var present := 0
	for dz: int in [-1, 0]:
		for dx: int in [-1, 0]:
			var column := Vector2i(corner.x + dx, corner.y + dz)
			if ctx.under_depth.has(column):
				present += 1
				depth = minf(depth, float(ctx.under_depth[column]))
				bottom = minf(bottom, float(ctx.under_bottom[column]))
	if present == 0:
		return Vector3(corner.x, fallback_y, corner.y)
	var drop := 0.0
	if present == 4:
		drop = minf(TAPER * pow(depth, TAPER_POWER), TAPER_MAX)
		drop *= 0.85 + 0.3 * _hash(Vector3i(corner.x, 7, corner.y))
	var at := Vector3(corner.x, bottom - drop, corner.y)
	if present == 4:  # 縁の角は横の面の下とそろえるので動かさない
		at += _jitter(at) * 3.0
	return at


static func _under_color(style: BiomeStyle, at: Vector3) -> Color:
	var layer := style.strata_color(at.y + _wave(at * 0.7) * 0.4)
	var deep := clampf(-(at.y + 4.0) / 10.0, 0.0, 1.0)
	return style.underside.lerp(layer, 0.35).darkened(0.12 + deep * 0.18)


static func _hash(cell: Vector3i) -> float:
	var h := sin(cell.x * 12.9898 + cell.y * 4.1414 + cell.z * 78.233) * 43758.5453
	return h - floorf(h)
