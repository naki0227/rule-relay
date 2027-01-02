class_name CameraRig
extends Node3D
## 三人称カメラ。対象の頭上を中心に、マウスで水平・垂直に回す。壁や天井に埋まらないよう、後ろへの距離（腕）を縮める。
##
## 画面を揺らさない（2027-01-02 本人の試遊「天井とかがあると画面がガクガクする。酔いそう」）: 前は SpringArm3D で、岩に
## 触れたコマに一気に縮み、離れたコマに一気に戻っていた。天井のふちや柱のそばを通るたびに、数 m の往復が見えていた。
## - 縮む: LOOK_AHEAD 秒先の場所でも腕の通り道を確かめ、当たる前から PULL_SPEED 以下で寄る
## - 戻る: HOLD 秒つづけて空いてから、ゆっくり戻す（すぐ次の岩があるなら戻らない）
## - 段を上がるなど、足もとが 1 コマで跳んだ分は STEP_EASE で追いつく。瞬間移動（SNAP より遠く）だけはその場で合わせる
## - 縮むのが間に合わない短い間は、目が岩の中を通る。その間は、人との間にある岩を描かない（near を、腕の通り道が
##   空いている所まで進める）。岩だけが画面いっぱいに映る瞬間を作らない
##
## 見上げたときの支点（2026-11-23 本人の判断「カメラの支点を上げる」）: 支点が頭の上 1.5 m のままだと、
## 見上げるほどカメラが足もとより下へ回り込み、腕が地面に当たって人の顔の前まで寄っていた
## （段の真下で見上げると、壁と顔だけになる。はじめての 10 分の通し・1-4 の縁のセル）。
## カメラが足もとの高さ + MIN_CAMERA_HEIGHT より下へ行く分だけ、支点を上げる（pivot_lift）。
## カメラはその高さを保ったまま、遠ざからずに上を向く。見上げの上限（MAX_PITCH）は変えていない。
## 照準の光線は今までどおりカメラから画面の中央へ投げるので（GameWorld.aimed_block）、支点を上げても
## 照準と狙う先はずれない。支点の真上に地形（天井・張り出し）があれば、そこまでしか上げない。
##
## 肩越しのずれ（2026-11-30。報告書 F13）: 画面は h_offset で右へ SHOULDER ずらした目から描く。腕は
## 真ん中の線しか見ないので、すぐ右に岩があると、ずらした目が岩の中に入っていた（3-5 でレバーのそばから西を向くと、
## 見張り岩の中から狙っているセルの輪郭（裏返しの箱）だけが見え、画面全体が黄色くなった）。腕の先から右へ光線を
## 投げ、岩があればその手前（SHOULDER_MARGIN）までしかずらさない。照準の光線は画面の真ん中（ずらした目）から
## 投げるので、ずれを縮めても照準と狙う先は合ったまま。

const SENSITIVITY: float = 0.003
const MIN_PITCH: float = deg_to_rad(-70.0)
const MAX_PITCH: float = deg_to_rad(30.0)
const DISTANCE: float = 5.5
## 回転の中心（支点）の、足もとからの高さ（見上げていないとき）。
const PIVOT_HEIGHT: float = 1.5
## 見上げたとき、カメラが足もとからこれより下へ行かないよう支点を上げる（m。目の高さより少し下。仮の値）。
const MIN_CAMERA_HEIGHT: float = 1.0
## 支点を上げたとき、上の地形との間に残すすき間（m）。
const CEILING_GAP: float = 0.3
## 肩越しのずれ（m。カメラの右へ）と、右の地形との間に残すすき間（m）。
const SHOULDER: float = 0.6
const SHOULDER_MARGIN: float = 0.25

## 腕の通り道を確かめる球の半径（m）。
const PROBE_RADIUS: float = 0.2
## 何秒先の場所まで、腕が当たらないかを見ておくか。
const LOOK_AHEAD: float = 0.3
## 腕が縮む・戻る速さの上限（m/秒）と、追いつく時間（秒）。
const PULL_SPEED: float = 13.0
const PULL_EASE: float = 0.09
const RELEASE_SPEED: float = 4.5
const RELEASE_EASE: float = 0.45
## 何秒つづけて空いていたら、腕を戻し始めるか。
const HOLD: float = 0.45
## 足もとの段差・天井で止まる支点・肩越しのずれが追いつく時間（秒）。
const STEP_EASE: float = 0.1
## 1 コマでこれより遠くへ動いたら、瞬間移動としてその場で合わせる（m）。
const SNAP: float = 2.0
## 描き始める距離（m）。目が岩の中にある間も、人の手前 KEEP_NEAR までは進めない（人を切らない）。
const NEAR: float = 0.05
const KEEP_NEAR: float = 0.7

## look_toward で見上げる上限。
const LOOK_UP: float = deg_to_rad(4.0)

var target: Node3D
var yaw: float = 0.0
var pitch: float = deg_to_rad(-20.0)

var _camera: Camera3D
var _lift: float = 0.0
## 上の天井で、上げきれていない支点の高さ（m）。
var _held_down: float = 0.0
var _wanted_lift: float = 0.0
## いまの腕の長さ（m）と、腕の通り道が空いてからの時間（秒）。
var _length: float = DISTANCE
var _clear_for: float = 0.0
## いまの場所で、腕の通り道が空いている長さ（m）。
var _room_now: float = DISTANCE
## 足もとが 1 コマで跳んだ高さのうち、まだ追いついていない分（m）。
var _step_debt: float = 0.0
var _probe := SphereShape3D.new()
var _followed: Node3D
var _last_at := Vector3.ZERO
var _last_yaw: float = 0.0
var _drift := Vector3.ZERO


## 見上げの角度 p で、支点を足もとからどれだけ上げるか（m。上の地形は見ない）。
## カメラは腕の先（支点から DISTANCE 後ろ）なので、高さは PIVOT_HEIGHT - DISTANCE * sin(p)。
static func pivot_lift(p: float) -> float:
	return maxf(0.0, MIN_CAMERA_HEIGHT - (PIVOT_HEIGHT - DISTANCE * sin(p)))


## 見上げの角度 p での、支点の足もとからの高さ（m。上の地形は見ない）。テストの照準合わせにも使う。
static func pivot_height(p: float) -> float:
	return PIVOT_HEIGHT + pivot_lift(p)


func _ready() -> void:
	_probe.radius = PROBE_RADIUS
	_camera = Camera3D.new()
	_camera.current = true
	_camera.fov = 70.0
	# 肩越しにして、照準（画面中央）がキャラクターに重ならないようにする
	_camera.h_offset = SHOULDER
	_camera.position.z = DISTANCE
	add_child(_camera)


func camera() -> Camera3D:
	return _camera


## いま支点を上げている高さ（m。上の地形で止めた後）。
func lift() -> float:
	return _lift


## いまの腕の長さ（支点から真ん中の目まで。m）。
func arm_length() -> float:
	return _length


func rotate_by(mouse_delta: Vector2) -> void:
	yaw -= mouse_delta.x * SENSITIVITY
	pitch = clampf(pitch - mouse_delta.y * SENSITIVITY, MIN_PITCH, MAX_PITCH)


## 足もとから offset だけ先の物が、画面の上のほうに入る向きにする（始まりに遠くの旗を見せる）。
## 足もとの道も見えるよう、見上げは LOOK_UP まで。いつもの見下ろしより下へは向けない。
func look_toward(offset: Vector3) -> void:
	yaw = atan2(-offset.x, -offset.z)
	var flat := Vector2(offset.x, offset.z).length() + DISTANCE
	var rise := atan2(offset.y - PIVOT_HEIGHT - 1.0, flat)
	pitch = clampf(rise - deg_to_rad(23.0), pitch, LOOK_UP)


func _physics_process(delta: float) -> void:
	rotation = Vector3(pitch, yaw, 0.0)
	if target == null or not is_inside_tree():
		return
	var at := target.global_position
	var snap := target != _followed or at.distance_to(_last_at) > SNAP
	_note_motion(at, snap, delta)
	var base := at + Vector3(0.0, PIVOT_HEIGHT, 0.0)
	var want := pivot_lift(pitch)
	var room := _clear_lift(base, want)
	# 見上げ・見下ろしの分はその場で（天井の手前まで）合わせ、歩いて天井に入った・出た分だけをならす
	var short := want - room
	_held_down = move_toward(_held_down, short, absf(want - _wanted_lift))
	_held_down = short if snap else lerpf(_held_down, short, _ease(STEP_EASE, delta))
	_wanted_lift = want
	_lift = maxf(0.0, want - _held_down)
	global_position = base + Vector3(0.0, _lift + _step_debt, 0.0)
	_follow_length(_wanted_length(base + Vector3(0.0, room, 0.0)), snap, delta)
	_camera.position.z = _length
	var blocked := _length - _room_now
	_camera.near = clampf(blocked, NEAR, maxf(NEAR, _length - KEEP_NEAR))
	var shoulder := _clear_shoulder()
	_camera.h_offset = (
		shoulder if snap else lerpf(_camera.h_offset, shoulder, _ease(STEP_EASE, delta))
	)
	if absf(_camera.h_offset - shoulder) < 0.001:
		_camera.h_offset = shoulder


static func _ease(seconds: float, delta: float) -> float:
	return 1.0 - exp(-delta / seconds)


## 人の動きから、この先の場所の見当と、1 コマで跳んだ段差を覚える。
func _note_motion(at: Vector3, snap: bool, delta: float) -> void:
	if snap:
		_drift = Vector3.ZERO
		_step_debt = 0.0
	else:
		var moved := at - _last_at
		var flat := Vector3(moved.x, 0.0, moved.z) / delta
		_drift = _drift.lerp(flat, _ease(STEP_EASE, delta))
		_step_debt *= exp(-delta / STEP_EASE)
		# 速さで説明できない上下（段差補助で乗り上げた分）
		var expected := 0.0
		if target is CharacterBody3D:
			expected = (target as CharacterBody3D).get_real_velocity().y * delta
		if absf(moved.y) > 0.12 and absf(moved.y - expected) > 0.1:
			_step_debt = clampf(_step_debt - (moved.y - expected), -1.2, 1.2)
	_followed = target
	_last_at = at


## 腕の長さの目標: いまの場所と、LOOK_AHEAD 秒先の場所・向きの、短いほう。
func _wanted_length(pivot: Vector3) -> float:
	var back := Basis.from_euler(Vector3(pitch, yaw, 0.0)).z
	var now := _room(pivot, back * DISTANCE)
	_room_now = now
	var turn := clampf(angle_difference(_last_yaw, yaw) * 6.0, -0.5, 0.5)
	_last_yaw = yaw
	var step := _drift * LOOK_AHEAD
	if step.length() < 0.05 and absf(turn) < 0.02:
		return now
	var next := pivot + step * (_room(pivot, step) / maxf(step.length(), 0.001))
	var turned := Basis.from_euler(Vector3(pitch, yaw + turn, 0.0)).z
	return minf(now, _room(next, turned * DISTANCE))


## from から motion だけ球を動かして、地形に当たるまでの距離（m）。
func _room(from: Vector3, motion: Vector3) -> float:
	if motion.length() < 0.001:
		return 0.0
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _probe
	query.transform.origin = from
	query.motion = motion
	query.collision_mask = Tuning.LAYER_TERRAIN
	return motion.length() * get_world_3d().direct_space_state.cast_motion(query)[0]


func _follow_length(wanted: float, snap: bool, delta: float) -> void:
	if snap:
		_length = wanted
		_clear_for = 0.0
	elif wanted < _length:
		_clear_for = 0.0
		var pull := (_length - wanted) * _ease(PULL_EASE, delta)
		_length -= minf(pull, PULL_SPEED * delta)
	else:
		_clear_for += delta
		if _clear_for >= HOLD:
			var release := (wanted - _length) * _ease(RELEASE_EASE, delta)
			_length += minf(release, RELEASE_SPEED * delta)


## 肩越しのずれ: 腕の先（真ん中の目）から右へ SHOULDER ずらした目が、地形の中に入らない長さ。
func _clear_shoulder() -> float:
	var center := global_position + global_basis.z * _length
	var right := global_basis.x
	var query := PhysicsRayQueryParameters3D.create(
		center, center + right * (SHOULDER + SHOULDER_MARGIN), Tuning.LAYER_TERRAIN
	)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return SHOULDER
	var room := center.distance_to(hit["position"] as Vector3) - SHOULDER_MARGIN
	return clampf(room, 0.0, SHOULDER)


## 支点を want だけ上げたいとき、真上の地形に当たらない高さ（当たれば、その手前 CEILING_GAP まで）。
func _clear_lift(base: Vector3, want: float) -> float:
	if want <= 0.0 or not is_inside_tree():
		return want
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(
		base, base + Vector3(0.0, want + CEILING_GAP, 0.0), Tuning.LAYER_TERRAIN
	)
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return want
	return clampf((hit["position"] as Vector3).y - base.y - CEILING_GAP, 0.0, want)
