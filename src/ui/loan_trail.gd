class_name LoanTrail
extends Control
## 自分のホットバーと貸し先の間をメダルが行き来する。実際の台帳の変更だけを表示。
## 選択中に貸し先が画面を出たときは、縁で方向を案内する。

const DURATION := 0.44
const EDGE := Vector2(94, 180)


class Flight:
	var slot: HotbarSlot
	var at: Vector3
	var icon: Texture2D
	var returning: bool
	var elapsed := 0.0


var world: GameWorld
var _loans: Dictionary[int, Vector3] = {}
var _held: Dictionary[int, bool] = {}
var _flights: Array[Flight] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_PAUSABLE


func sync(slots: Array[HotbarSlot], me: int) -> void:
	var loans: Dictionary[int, Vector3] = {}
	var held: Dictionary[int, bool] = {}
	for slot in slots:
		var token := slot.token
		if token == null:
			continue
		if token.is_in_vessel():
			held[token.id] = true
			if _loans.has(token.id):
				_fly(slot, _loans[token.id], true)
		elif token.is_lent() and token.lender_id == me:
			var point := _target(token)
			if point.is_finite():
				loans[token.id] = point
				if _held.has(token.id):
					_fly(slot, point, false)
	_loans = loans
	_held = held
	queue_redraw()


func _target(token: RuleToken) -> Vector3:
	if token.is_range:
		return token.range_center
	var id := token.holder_ids[0]
	if world.blocks.has(id):
		return world.blocks[id].global_position
	if world.creatures.has(id):
		return world.creatures[id].global_position + Vector3.UP * 0.5
	return Vector3.INF


func _fly(slot: HotbarSlot, at: Vector3, returning: bool) -> void:
	for old: Flight in _flights.duplicate():
		if old.slot == slot:
			_flights.erase(old)
	var flight := Flight.new()
	flight.slot = slot
	flight.at = at
	flight.icon = ItemIcons.for_token(slot.token)
	flight.returning = returning
	_flights.append(flight)


func _process(delta: float) -> void:
	if not is_instance_valid(world) or (_flights.is_empty() and _loans.is_empty()):
		return
	for id in _loans:
		var token := world.ledger.token(id)
		if token != null and token.is_lent():
			var point := _target(token)
			if point.is_finite():
				_loans[id] = point
	for i in range(_flights.size() - 1, -1, -1):
		_flights[i].elapsed += delta
		if _flights[i].elapsed >= DURATION:
			_flights.remove_at(i)
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(world) or world.camera_rig == null or size.y < EDGE.y * 2:
		return
	var camera := world.camera_rig.camera()
	if camera == null or not camera.is_current():
		return
	for flight in _flights:
		var end := _project(camera, flight.at)
		var start := flight.slot.get_global_rect().get_center() - global_position
		if flight.returning:
			var swap := start
			start = end
			end = swap
		var t := flight.elapsed / DURATION
		var center := _arc(start, end, t)
		for i in range(1, 7):
			var past := t - i * 0.034
			if past > 0:
				draw_circle(_arc(start, end, past), 7 - i, Color(UiTheme.CREAM, 0.85))
		var radius := 16.0 + 16.0 * sin(PI * t)
		draw_texture_rect(
			flight.icon, Rect2(center - Vector2.ONE * radius, Vector2.ONE * radius * 2), false
		)
	var vessel := world.selected_vessel()
	if vessel == null or not _loans.has(vessel.token_id):
		return
	var at := _loans[vessel.token_id]
	if (
		not camera.is_position_behind(at)
		and Rect2(Vector2.ZERO, size).has_point(camera.unproject_position(at))
	):
		return
	var pin := _project(camera, at)
	var heading := (pin - size * 0.5).normalized()
	var side := heading.orthogonal() * 12
	draw_colored_polygon(
		PackedVector2Array(
			[pin + heading * 48, pin + heading * 29 + side, pin + heading * 29 - side]
		),
		UiTheme.INK
	)
	draw_circle(pin, 31, UiTheme.INK)
	draw_circle(pin, 28, UiTheme.CREAM)
	var icon := ItemIcons.for_token(world.ledger.token(vessel.token_id))
	draw_texture_rect(icon, Rect2(pin - Vector2(24, 24), Vector2(48, 48)), false)


func _arc(start: Vector2, end: Vector2, t: float) -> Vector2:
	return start.lerp(end, t) + Vector2.UP * sin(PI * t) * minf(120, start.distance_to(end) * 0.23)


func _project(camera: Camera3D, at: Vector3) -> Vector2:
	var center := size * 0.5
	var delta := camera.unproject_position(at) - center
	if camera.is_position_behind(at):
		delta = -delta.normalized() * size.length()
		if delta.length_squared() < 1:
			delta = Vector2.DOWN * size.y
	var bounds := center - EDGE
	var factor := maxf(absf(delta.x) / bounds.x, absf(delta.y) / bounds.y)
	return center + delta / maxf(1.0, factor)
