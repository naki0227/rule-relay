class_name HubClearance
extends RefCounted
## 広場の置物を置いてよい場所の決まり（純粋な計算。docs/adr/0025・0027）。当たり判定のある置物（HubProps.is_solid）は、
## 次のどれからも離す。離せなければ置かない（固定の置物は layout.rejected に残し、テストで落とす）。
## - 洞くつの口のくぼみと、口の前の通り道（APPROACH の長さ。口が向いている側。幅は口より少し広い MOUTH_HALF）
## - ステージから戻った人の立ち位置・そのときのカメラ・その間の視線（CaveSpots。カメラのばねは置物に当たるので）
## - 出現地点と、そのときのカメラ
## - 道（HubPlan.paths。橋・階段・門・仕掛けへの通り道）と、仕掛けのブロック・鐘
## - 建物の区画と、その前の生き物の庭（HubPlan.plots。建っていなくても空けておく。木の並びが進行で変わらない）
## - ほかの置物（PROP_GAP。人がすき間に挟まらない）
## 足もとの小物（草花・小石）は当たり判定が無いので、口のくぼみと立ち位置だけ避ける（OverworldScenery）。

const APPROACH := 4.0
const MOUTH_HALF := 1.7
const SPOT_RADIUS := 0.6
const CAMERA_RADIUS := 1.0
const SIGHT_HALF := 0.5
## 区域とのすき間・置物どうしのすき間
const ZONE_GAP := 0.3
const PROP_GAP := 1.0

## [中心（Vector2）, 半径, 名前]
var _discs: Array = []
## [a, b, 幅の半分, 名前, この高さより上の置物は見ない（無ければ全部見る）]
var _segments: Array = []
## 置いた置物: [中心, 半径]
var _solids: Array = []


func _init(layout: OverworldLayout, def: StageDef) -> void:
	for cave in layout.caves:
		var at := Vector2(cave.position.x, cave.position.z)
		var ahead := Basis(Vector3.UP, cave.facing) * Vector3.FORWARD
		var flat := Vector2(ahead.x, ahead.z)
		# くぼみと口の前。山の上（天井より上）の飾りは、くぼみの上でも置ける
		_segments.append(
			[
				at - flat * float(HubPlan.MOUTH_DEPTH),
				at + flat * APPROACH,
				MOUTH_HALF,
				"cave %s" % cave.world_id,
				cave.position.y + HubPlan.MOUTH_HEIGHT
			]
		)
		for spot in cave.returns:
			var cam := CaveSpots.camera_point(spot, cave.return_view_yaw)
			var s := Vector2(spot.x, spot.z)
			var c := Vector2(cam.x, cam.z)
			_discs.append([s, SPOT_RADIUS, "return %s" % cave.world_id])
			_discs.append([c, CAMERA_RADIUS, "return camera %s" % cave.world_id])
			_segments.append([s, c, SIGHT_HALF, "return sight %s" % cave.world_id])
	for spawn in def.spawn_points:
		var s := Vector2(spawn.x, spawn.z)
		_discs.append([s, SPOT_RADIUS, "spawn"])
		_segments.append([s, s + Vector2(0.0, CameraRig.DISTANCE), SIGHT_HALF, "spawn camera"])
	for path in HubPlan.paths():
		for i in range(1, path.size()):
			_segments.append([path[i - 1], path[i], HubPlan.PATH_HALF, "path"])
	for b in def.blocks:
		_discs.append([Vector2(b.cell.x + 0.5, b.cell.z + 0.5), 1.2, "block %s" % b.key])
	for bell in def.bells:
		_discs.append([Vector2(bell.position.x, bell.position.z), 1.5, "bell"])
	for entry: Array in HubPlan.all_plots():
		var plot := entry[2] as Array
		var at := plot[0] as Vector3
		var yard := HubPlan.yard_of(plot)
		var name := "plot %s %d" % [entry[0], entry[1]]
		_discs.append([Vector2(at.x, at.z), HubPlan.PLOT_RADIUS, name])
		_discs.append([Vector2(yard.x, yard.z), HubPlan.YARD_RADIUS, name])


## at に足もとの半径 radius の置物を置けるか。skip の名前の区域（自分の区画）は見ない。
func fits(at: Vector3, radius: float, skip: String = "") -> bool:
	return blocker(at, radius, skip) == ""


## 置けない理由（いちばん先に見つかった区域の名前）。置ければ ""。
func blocker(at: Vector3, radius: float, skip: String = "") -> String:
	var p := Vector2(at.x, at.z)
	for disc: Array in _discs:
		if String(disc[2]) != skip and p.distance_to(disc[0]) < float(disc[1]) + radius + ZONE_GAP:
			return String(disc[2])
	for seg: Array in _segments:
		if seg.size() > 4 and at.y >= float(seg[4]):
			continue
		var near := Geometry2D.get_closest_point_to_segment(p, seg[0], seg[1])
		if p.distance_to(near) < float(seg[2]) + radius + ZONE_GAP:
			return String(seg[3])
	for solid: Array in _solids:
		if p.distance_to(solid[0]) < float(solid[1]) + radius + PROP_GAP:
			return "prop"
	return ""


## at が、置いた当たり判定のある置物の足もと（半径）の中か（足もとの小物を、置物の当たり判定に埋めないため）。
func under_solid(at: Vector3) -> bool:
	var p := Vector2(at.x, at.z)
	for solid: Array in _solids:
		if p.distance_to(solid[0]) < float(solid[1]):
			return true
	return false


## 置物を置く（当たり判定のある置物は、置ける場所でだけ）。置けたら true。fixed なら置けなかった物を
## layout.rejected に残す（建物・立て札など、決まった場所の置物。テストで落とす）。
func place(
	layout: OverworldLayout, spec: OverworldLayout.PropSpec, fixed: bool, skip := ""
) -> bool:
	if HubProps.is_solid(spec.model):
		var radius := HubProps.footprint(spec.model, spec.scale)
		if not fits(spec.position, radius, skip):
			if fixed:
				layout.rejected.append(
					(
						"%s at %s: %s"
						% [spec.model, spec.position, blocker(spec.position, radius, skip)]
					)
				)
			return false
		_solids.append([Vector2(spec.position.x, spec.position.z), radius])
	layout.props.append(spec)
	return true


## 立て札の柱（置物ではないが当たり判定がある）を、置いた置物として覚える。置けなければ rejected に残す。
func place_sign(layout: OverworldLayout, sign: OverworldLayout.SignSpec) -> void:
	var radius := HubProps.footprint("hub_lamp")
	if not fits(sign.position, radius):
		layout.rejected.append("sign at %s: %s" % [sign.position, blocker(sign.position, radius)])
	_solids.append([Vector2(sign.position.x, sign.position.z), radius])
	layout.signs.append(sign)
