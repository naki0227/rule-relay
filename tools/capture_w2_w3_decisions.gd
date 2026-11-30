extends "res://tools/capture_w2_w3_audit.gd"
## 2026-11-30 の本人の判断（「全部おすすめでいい」）で変えた所を、人の速さの通しで撮る
## （docs/reports/2026-11-24-w2-w3-audit.md の「本人の判断（2026-11-30）」）。道具は capture_w2_w3_audit.gd と同じ
## （ゲームと同じ入力・瞬間移動しない・lavapipe ＋ xvfb、Forward+、1280×720、--fixed-fps 60）:
##   ... --script res://tools/capture_w2_w3_decisions.gd -- <出力のフォルダ>
## 撮るもの: 2-3 の鐘の光の柱・3-1 の低くした砂丘・3-6 の低くした岩・3-5 のレバーのそば（画面が一色にならない）。


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	out_dir = args[0] if not args.is_empty() else "docs/images/w2-w3-teaching/decisions"
	DirAccess.make_dir_recursive_absolute(out_dir)
	_clean()
	game = (load("res://scenes/prototype_island.tscn") as PackedScene).instantiate() as GameRoot
	root.add_child(game)
	await _wait(40)
	RenderingServer.render_loop_enabled = false
	await _title()
	await _seconds(1.0)
	for entry: Array in [
		["three_bells", _bells_23],
		["w3_dash_beach", _dune_31],
		["w3_cloud_corridor", _rock_36],
		["w3_gap_relay", _lever_35],
	]:
		game.director.enter_stage(String(entry[0]))
		await _wait(20)
		_prelearn()
		await (entry[1] as Callable).call()
		game.director.enter_stage(StageCatalog.HUB_ID)
		await _wait(20)
	_finish()


## 2-3: 出現地点から北・東を見ると、鳴らす鐘の上に青緑の光の柱。東の鐘を鳴らすと、その柱は消える。
func _bells_23() -> void:
	await _seconds(3.5)  # 目的の札が大きく出ている間は待つ
	await _turn_to(0.05, deg_to_rad(4.0))
	await _seconds(0.3)
	await _cap("2-3-bell-beams-north", "from the spawn: the north bell's column over its pillar")
	await _turn_to(-1.25, deg_to_rad(2.0))
	await _seconds(0.3)
	await _cap("2-3-bell-beams-east", "turning east: the east bell's column across the gap")
	await _turn_to(1.2, deg_to_rad(2.0))
	await _seconds(0.3)
	await _cap("2-3-bell-beams-west", "turning west: the west bell's column on the hill")
	await _walk_to(Vector3(9.5, 0.0, 1.5))
	await _give(_block("launcher"), THROW)
	await _bell_rang("east_bell")
	await _seconds(0.5)
	await _turn_to(-0.6, deg_to_rad(2.0))
	await _seconds(0.3)
	await _cap("2-3-east-rang", "the east bell rang: its column is gone, the north one remains")


## 3-1: 砂丘は高さ 2。うさぎが上がったあと、ふもとから見上げずに（10〜15 度）うさぎに照準が合う。
func _dune_31() -> void:
	var bunny := _creature("bunny")
	await _walk_to(Vector3(0.0, 0.0, 3.5), 0.4)
	await _give(bunny, RIGHT)
	await _give(bunny, RuleAction.Kind.JUMP)
	await _wish_met("bunny")
	await _walk_to(Vector3(-2.5, 0.0, 0.5), 0.3)
	await _aim_sweep(bunny)
	await _seconds(0.3)
	_note("aim", "pitch %.0f deg" % rad_to_deg(_w().camera_rig.pitch))
	await _cap(
		"3-1-dune", "the bunny on the lowered dune (2), aimed from the foot to take the jump back"
	)


## 3-6: 岩は高さ 5。動物が登ったあと、橋のたもとから「投げる」の届き方で動物に照準が合う。
func _rock_36() -> void:
	await _ring("harbor_bell")
	await _ride(
		"harbor_south",
		Vector3(-2.5, 1.0, 4.4),
		Vector3i(-3, 0, 3),
		Vector3i(-3, 0, 2),
		Vector3(-2.5, 1.0, 1.5)
	)
	var north := _block("harbor_north")
	await _until(
		func() -> bool: return north.cell() == Vector3i(-3, 0, 0) and north.is_grounded(), 900
	)
	await _walk_to(Vector3(-2.5, 1.0, -1.5), 0.35, 120)
	await _pick_at(Vector3(-4.5, 1.0, -3.5))
	await _ride(
		"cloud_shuttle",
		Vector3(3.5, 1.0, -5.4),
		Vector3i(3, 0, -7),
		Vector3i(3, 0, -8),
		Vector3(3.5, 1.0, -9.5)
	)
	var critter := _creature("cloud_wish")
	await _walk_to(Vector3(-5.5, 1.0, -12.4), 0.4)
	await _give(critter, CLIMB)
	await _give(critter, RIGHT)
	await _wish_met("cloud_wish")
	await _walk_to(Vector3(2.0, 1.0, -13.6), 0.3)
	await _tap(&"toggle_reach")
	await _aim_sweep(critter)
	await _seconds(0.3)
	_note("aim", "pitch %.0f deg" % rad_to_deg(_w().camera_rig.pitch))
	await _cap(
		"3-6-rock", "the creature on the lowered rock (5), aimed from the bridge foot (throw reach)"
	)
	await _give(critter, THROW, TriggerMode.Kind.NONE, true)
	await _bell_rang("sky_bell")
	await _seconds(0.5)
	await _cap("3-6-bridge", "the nut rang the bell on the pillar; the sky bridge is up")


## 3-5: レバーのそばで西を向く（前は肩越しの目が見張り岩の中に入って、画面全体が黄色になった）。
func _lever_35() -> void:
	await _walk_to(Vector3(5.5, 0.0, 0.5), 0.3)
	await _give(_block("launcher"), THROW, TriggerMode.Kind.NONE, true)
	await _bell_rang("bridge_bell")
	await _walk_to(Vector3(0.0, 0.0, 0.5), 0.3)
	await _walk_to(Vector3(0.0, 0.0, -10.5), 0.35, 400)
	await _walk_to(Vector3(-2.5, 0.0, -10.6), 0.3)
	await _seconds(0.3)
	var cam := _w().camera_rig.camera()
	_note("camera", "shoulder offset %.2f m (eye %s)" % [cam.h_offset, LightColumn.eye_of(cam)])
	await _cap("3-5-lever", "beside the lever facing west: no colour flood")
