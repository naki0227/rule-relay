class_name SpectateView
extends RefCounted
## 死亡観戦・待機中の自分の画面（PartyDirector が毎フレーム呼ぶ。もとは PartyDirector._update_spectate）。
## 観戦中は自分のアバターを隠して止め、生きている仲間を映す。


static func update(director: PartyDirector) -> void:
	var world := director.world
	if world.player == null:
		return
	var spectating := director.is_spectating()
	world.player.visible = not spectating
	world.player.set_physics_process(not spectating)
	world.player.collision_layer = 0 if spectating else Tuning.LAYER_PLAYER
	if world.camera_rig == null:
		return
	var target: Node3D = world.player
	if spectating:
		for player_id in director.lifecycle.players_in(PartyLifecycle.State.ACTIVE):
			var avatar := world.avatar_of(player_id)
			if avatar != null and avatar != world.player:
				target = avatar
				break
	world.camera_rig.target = target
