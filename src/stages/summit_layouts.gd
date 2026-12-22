class_name SummitLayouts
extends RefCounted
## W7: 同じ空・川・塔の仕掛けを、単独の島と最終祭りの両方で使う。
## 橋の入力とCPは島をまたがない。祭りの五区間の基準高・幅・Zは別々に指定。

const J := RuleAction.Kind.JUMP
const T := RuleAction.Kind.THROW
const V := RuleAction.Kind.SWIM
const F := RuleAction.Kind.FLOAT
const H := RuleAction.Kind.HEAVY


static func foot(stage: StageDef) -> void:
	_air(stage, 10)
	_foot_leeward_bridge(stage)
	CampaignKit.stone(stage, "foot_step", Vector3i(-4, 0, -23))
	VariantKit.hint(stage, Vector3(1.5, 0, -22.5), "lend", "左クリック", "段か台を使って登り、木の実を鐘へ")


## 風の向こうに着くことと、資材を風下の橋に届かせることは別。
## 西は風下を読み、重いを外した箱を風筋に移す。東は岩の角を回し、同じ橋を支える。
static func _foot_leeward_bridge(stage: StageDef) -> void:
	var weights := PackedStringArray(["wind_weight", "lee_weight"])
	if not VariantKit.coop(stage):
		LayoutTerrain.cut(stage, -16, -20, 10, -17)
		CampaignKit.stone(stage, "wind_box", Vector3i(-12, 0, -15))
		VariantKit.plate(stage, "wind_weight", Vector3i(-7, 0, -14))
		CampaignKit.bridge(stage, "waiting_path", Vector2i(-8, -20), Vector2i(3, 4), 0, weights)
	else:
		stage.block("wind_box").cell = Vector3i(-12, 0, -15)
		for plate in stage.mechanisms.plates:
			if plate.key == "wind_weight":
				plate.cell = Vector3i(-7, 0, -14)
				plate.required_weight = 1
		for door in stage.mechanisms.doors:
			if door.key == "waiting_path":
				door.sources = weights
				door.mode = MechanismSpecs.DoorMode.HELD
	stage.block("wind_box").tokens.append(StageDef.TokenSpec.new(H))
	stage.nature.add_wind(Vector3i(-12, 0, -14), Vector3i(-8, 3, -14), Vector3i(1, 0, 0))
	CampaignKit.stone(stage, "lee_box", Vector3i(3, 0, -16))
	VariantKit.plate(stage, "lee_weight", Vector3i(2, 0, -15))
	LayoutTerrain.shelf(stage, 3, -15, 3, -15, 1)
	VariantKit.support(stage, weights, "風下へ重りを送り、橋を支える")
	stage.hint_spots = stage.hint_spots.filter(
		func(h: StageDef.HintSpot) -> bool: return h.text.find("その場で取り戻せる") < 0
	)
	VariantKit.hint(stage, Vector3(-12.5, 0, -15.5), "recall", "F・S", "重いを外し、箱を風の筋へ。風の終点が橋の板")
	VariantKit.hint(stage, Vector3(3.5, 0, -14.5), "push", "A・S", "東では岩を角から回して、空いている板へ")


## 7-1, 7-6: 滑空側が尾根、尾根側が次の広場を開く。
static func _air(stage: StageDef, right: int) -> void:
	LayoutTerrain.shelf(stage, -16, -7, -15, -4, 1)
	if not VariantKit.coop(stage):
		LayoutTerrain.shelf(stage, 3, -12, 5, -11, 0)
		VariantKit.hint(stage, Vector3(-5.5, 1, 4.5), "wind", "移動", "重いは西の尾根。風船は中央の追い風に乗ろう")
		return
	VariantKit.banks(stage, Vector3(3.5, 1, 5.5), Vector3(-5.5, 1, 6.5))
	# 追い風の中央の着地点を空け、降りた人が横から触れるようにする。
	stage.bells.append(StageDef.BellSpec.new("wind_call", Vector3(2.5, 0, -13.5)))
	LayoutTerrain.cut(stage, -14, -11, -14, -8)
	VariantKit.latched_bridge(
		stage, "wind_wait", Vector2i(-14, -11), Vector2i(2, 4), 1, ["wind_call"]
	)
	CampaignKit.stone(stage, "wind_box", Vector3i(-12, 0, -14))
	VariantKit.plate(stage, "wind_weight", Vector3i(-12, 0, -14), 4)
	LayoutTerrain.cut(stage, -16, -20, right, -17)
	VariantKit.latched_bridge(
		stage, "waiting_path", Vector2i(-8, -20), Vector2i(3, 4), 0, ["wind_weight"]
	)
	VariantKit.hint(stage, Vector3(-12.5, 0, -14.5), "plate", "左クリック", "箱に重いを渡すと次の道。その場で取り戻せるよ")
	for count in range(3, 5):
		stage.helpers[count] = [StageDef.PlacementSpec.in_world(F, Vector3(4.5, 1, 6.5))]
		if count == 4:
			stage.helpers[count].append(StageDef.PlacementSpec.in_world(H, Vector3(-4.5, 1, 6.5)))


## 7-2: 遠い雲棚を使うか、動物を小山の板へ。協力は先に転送先を空ける。
static func cloud(stage: StageDef) -> void:
	LayoutTerrain.shelf(stage, 2, -6, 5, -5, 1)
	CampaignKit.stone(stage, "cloud_step", Vector3i(2, 0, -21))
	if VariantKit.coop(stage):
		VariantKit.banks(stage, Vector3(2.5, 1, 4.5), Vector3(-3.5, 1, 4.5))
		CampaignKit.stone(stage, "cloud_box", Vector3i(-6, 0, -14))
		# 箱が開始時に勝手に逆転送されない。人が帰る挙動には影響しない。
		stage.mechanisms.warps[1].needs_forward = true
		VariantKit.plate(stage, "cloud_plate", Vector3i(-5, 0, -14))
		LayoutTerrain.cut(stage, -8, -19, 8, -16)
		var next := VariantKit.latched_bridge(
			stage,
			"cloud_path",
			Vector2i(-4, -19),
			Vector2i(3, 4),
			0,
			["knoll_plate", "cloud_plate"]
		)
		next.require_all = true
		VariantKit.hint(stage, Vector3(-5.5, 0, -12.5), "push", "D", "箱を右へ。小山の板とそろえば次の棚へ")
	else:
		LayoutTerrain.shelf(stage, 4, -9, 5, -8, 1, "sand")
		# こちらから受け皿に荷を残しても、西で先に小山を支えても、同じ道がつながる。
		LayoutTerrain.cut(stage, -8, -19, 8, -16)
		CampaignKit.stone(stage, "cloud_box", Vector3i(1, 0, -14))
		VariantKit.plate(stage, "cloud_plate", Vector3i(2, 0, -14))
		CampaignKit.bridge(
			stage,
			"cloud_path",
			Vector2i(-2, -19),
			Vector2i(4, 4),
			0,
			["knoll_plate", "cloud_plate"]
		)
		VariantKit.hint(stage, Vector3(3.5, 1, 1.5), "dash", "移動", "風船とダッシュで雲へ。板は東の箱か西の子に任せよう")
	VariantKit.support(stage, ["knoll_plate", "cloud_plate"], "小山か着地島で橋を支える")


static func tower(stage: StageDef) -> void:
	if VariantKit.coop(stage):
		VariantKit.banks(stage, Vector3(-7.5, 0, 1.5), Vector3(4.5, 0, 1.5))
	_tower(stage, 0)


## 7-3, 7-6: 風箱は最初の棚だけを支え、上の板で手ぶらで回収に戻れる。
static func _tower(stage: StageDef, z: int) -> void:
	stage.inlays = [Vector3i(6, -1, z + 2)]
	LayoutTerrain.shelf(stage, 11, z - 15, 12, z - 14, 3)
	# 西の重い板でも東の着地板でも塔の裂け目が閉じる。一度架かればおもりを持ち出せる。
	var coop := VariantKit.coop(stage)
	var upper := "upper_plate" if coop else "landing_plate"
	if not coop:
		VariantKit.plate(stage, upper, Vector3i(3, 2, z - 3), 1, Vector2i(3, 2))
	var ledge := stage.checkpoints.find(Vector3(2.5, 2, z - 6.5))
	if ledge >= 0:
		stage.checkpoints[ledge] = Vector3(2.5, 2, z - 5.5)
	LayoutTerrain.cut(stage, -8, z - 8, 10, z - 7)
	VariantKit.latched_bridge(
		stage,
		"tower_link",
		Vector2i(-4 if coop else 2, z - 8),
		Vector2i(4, 2),
		2,
		["crate_plate", upper]
	)
	VariantKit.require_result(stage, ClearCondition.activate("tower_link").titled("塔の裂け目に橋を架ける"))
	if not VariantKit.coop(stage):
		CampaignKit.stone(stage, "tower_post", Vector3i(6, 0, z))
		VariantKit.hint(stage, Vector3(3.5, 0, z + 0.5), "ban", "F", "札を脇の石へ移すか、西の風箱を使おう")
		return
	LayoutTerrain.cut(stage, 2, z - 5, 6, z - 2)
	VariantKit.latched_bridge(
		stage, "signed_exit", Vector2i(3, z - 5), Vector2i(3, 4), 2, ["crate_plate"]
	)
	VariantKit.plate(stage, "upper_plate", Vector3i(4, 2, z - 6), 1, Vector2i(2, 1))
	LayoutTerrain.cut(stage, -4, z - 2, -3, z - 2)
	VariantKit.latched_bridge(
		stage, "upper_return", Vector2i(-4, z - 2), Vector2i(2, 1), 1, ["upper_plate"]
	)
	CampaignKit.stone(stage, "tower_post", Vector3i(6, 0, z))
	VariantKit.hint(stage, Vector3(4.5, 2, z - 6.5), "plate", "移動", "板で西の道を戻せば、重いを取りにいける")
	VariantKit.hint(stage, Vector3(-0.5, 4, z - 21.5), "plate", "移動", "鐘は3.5秒。抜けた先の板で仲間を待とう")


static func river(stage: StageDef) -> void:
	if VariantKit.coop(stage):
		VariantKit.banks(stage, Vector3(3.5, 1, 4.5), Vector3(-7.5, 1, 2.5))
		LayoutTerrain.cut(stage, 8, -20, 11, -12)
		VariantKit.latched_bridge(
			stage, "shore_path", Vector2i(8, -16), Vector2i(4, 3), 1, ["dock_board"]
		)
	_river(stage, 1, 0, 16)
	_river_headwall(stage)
	_river_mooring(stage)
	CampaignKit.stone(stage, "terrace_step", Vector3i(4, 1, -19))
	VariantKit.hint(stage, Vector3(4.5, 1, -19.5), "push", "W", "石を北へ寄せると、台を使わなくても登れる")


## 水路の出口を支える二つの方法。泳ぐことではなく、資材を係留所か北岸の板に届ける。
static func _river_mooring(stage: StageDef) -> void:
	var moorings := PackedStringArray(["raft_moor", "dock_board"])
	VariantKit.plate(stage, "raft_moor", Vector3i(15, 0, -3))
	if VariantKit.coop(stage):
		stage.block("dock_box").cell = Vector3i(14, 1, -13)
		for plate in stage.mechanisms.plates:
			if plate.key == "dock_board":
				plate.cell = Vector3i(12, 1, -15)
		for door in stage.mechanisms.doors:
			if door.key == "shore_path":
				door.sources = PackedStringArray(["river_bell", "raft_moor", "dock_board"])
			elif door.key == "islet_link":
				door.sources = moorings
	else:
		CampaignKit.stone(stage, "dock_box", Vector3i(14, 1, -13))
		VariantKit.plate(stage, "dock_board", Vector3i(12, 1, -15))
	LayoutTerrain.shelf(stage, 14, -14, 14, -14, 2)
	LayoutTerrain.cut(stage, -10, -18, 19, -16)
	var path := CampaignKit.bridge(
		stage, "sluice_path", Vector2i(0, -18), Vector2i(5, 3), 1, moorings
	)
	path.cell.y = floori(Tuning.FALL_LIMIT_Y) - 1
	path.size.y = 1 - path.cell.y
	VariantKit.support(stage, moorings, "川の係留所か北岸の板に重りを残す")
	stage.checkpoints[1] = Vector3(13.5, 1, -12.5)
	VariantKit.hint(stage, Vector3(-6.5, 1, 1.0), "lend", "W", "岸から筏に貸し、後ろ向きに乗って押し出そう")
	VariantKit.hint(stage, Vector3(16.5, 1, -2.5), "push", "W", "流れの先で岸に降り、筏を北の係留板へ")
	VariantKit.hint(stage, Vector3(13.5, 1, -12.5), "push", "A・W", "泳いだら石を回して北岸の板へ。同じ橋がつながる")


## 川を渡ったら、右の水食洞を横切るか左の二段岩へ。祭りの川とは違う地形。
## 協力では乾いた棚の予備ジャンプはない。仲間の貸し借りか、先頭が開ける足場を使う。
static func _river_headwall(stage: StageDef) -> void:
	LayoutTerrain.cut(stage, -6, -30, 6, -21)
	var shelf := IslandMap.blank(Vector2i(-11, -37), 20, 19)
	shelf.fill(-6, -24, 6, -21, 3)
	shelf.fill(2, -27, 6, -25, 3)
	shelf.fill(-8, -27, -5, -25, 5)
	shelf.fill(-10, -30, -7, -28, 7)
	shelf.fill(-6, -36, 6, -28, 9)
	if VariantKit.coop(stage):
		# 上から開ければ一段ずつ、二人分のジャンプなら先に行ける。
		VariantKit.plate(stage, "waterfall_switch", Vector3i(-5, 9, -30), 1, Vector2i(9, 2))
		var gate: PackedStringArray = ["waterfall_switch"]
		VariantKit.latched_bridge(
			stage, "first_foothold", Vector2i(-5, -24), Vector2i(2, 1), 4, gate
		)
		VariantKit.latched_bridge(
			stage, "second_foothold", Vector2i(-8, -27), Vector2i(2, 1), 6, gate
		)
		VariantKit.latched_bridge(
			stage, "last_foothold", Vector2i(-7, -30), Vector2i(1, 2), 8, gate
		)
		VariantKit.hint(stage, Vector3(0.5, 3, -22.5), "lend", "左クリック", "二つのジャンプか手袋で上へ。板で後続の段を出そう")
	else:
		var spring := CampaignKit.lift(stage, shelf, Vector2i(-5, -23), "throat_spring")
		spring.tokens.append(StageDef.TokenSpec.new(J, false, TriggerMode.Kind.REPEAT))
		VariantKit.hint(stage, Vector3(-3.5, 3, -22.5), "recall", "F", "西は二段岩。跳ねる力を自分に集めてもいい")
	var top := OpenIslands.goal_hollow(shelf, -2, -34, 2, -33)
	stage.clear_condition = CampaignKit.clear_with(top, {}, ["river_bell"])
	stage.terrain_boxes.append_array(shelf.boxes())
	# 東は岩庇の下が入口。横に抜ければ水路の上に出られる。
	stage.terrain_boxes.append([Vector3i(2, 7, -27), Vector3i(6, 8, -26), "rock"])
	var climb := RuleAction.Kind.CLIMB
	CampaignKit.item(
		stage,
		climb,
		Vector3(5.5, 3, -22.5),
		RuleVessel.Part.HANDS,
		StageLoadout.equipment_name(climb)
	)
	VariantKit.hint(stage, Vector3(5.5, 3, -24.5), "equip", "移動", "ひさしの奥で壁をつかみ、左へ渡ろう")
	stage.checkpoints.append(Vector3(0.5, 3, -22.5))


## 7-4, 7-6: 筏は1人でも着岸可能。残りの人数分の足ひれは岸に置いておく。
static func _river(stage: StageDef, y: int, z: int, landing: int) -> void:
	LayoutTerrain.shelf(stage, landing + 3, z - 9, landing + 3, z - 8, y + 1)
	if not VariantKit.coop(stage):
		VariantKit.hint(stage, Vector3(-7.5, y, z + 1.5), "push", "W", "流れの先は東岸。木の実で小島の鐘も鳴らせる")
		return
	VariantKit.latched_bridge(
		stage, "river_landing", Vector2i(landing - 3, z - 11), Vector2i(3, 2), y, ["river_bell"]
	)
	CampaignKit.stone(stage, "dock_box", Vector3i(landing - 2, y, z - 14))
	VariantKit.plate(stage, "dock_board", Vector3i(landing - 3, y, z - 14))
	VariantKit.latched_bridge(
		stage, "islet_link", Vector2i(0, z - 11), Vector2i(2, 3), y, ["dock_board"]
	)
	var supply := stage.world_items[0 if z == 0 else 3].position
	for n in range(3, 5):
		if not stage.helpers.has(n):
			stage.helpers[n] = []
		for i in range(2, n):
			var fins := StageDef.PlacementSpec.in_world(V, supply + Vector3.LEFT * (i - 1))
			fins.item_name = "足ひれ"
			stage.helpers[n].append(fins)
	VariantKit.hint(stage, Vector3(landing - 1.5, y, z - 13.5), "push", "A", "西へ押せば、小島の人も歩いて帰れる")


## 7-5: 通る役と残る役を入れ替えても、石と動物に板を任せられる。
static func twin(stage: StageDef) -> void:
	VariantKit.support(stage, ["west_plate", "knoll_plate"], "西か小山の板を支える")
	VariantKit.support(stage, ["east_plate"], "東の板を支える")
	CampaignKit.stone(stage, "near_exit", Vector3i(1, 1, -22))
	LayoutTerrain.shelf(stage, 3, -30, 4, -30, 2)
	if VariantKit.coop(stage):
		VariantKit.banks(stage, Vector3(0.5, 1, 7.5), Vector3(-8.5, 1, 4.5))
		LayoutTerrain.cut(stage, -5, -2, -4, 8)
		var path := VariantKit.latched_bridge(
			stage, "knoll_path", Vector2i(-5, 4), Vector2i(2, 2), 1, ["west_plate", "east_plate"]
		)
		path.require_all = true
		VariantKit.latched_bridge(
			stage, "back_path", Vector2i(-5, -1), Vector2i(2, 2), 1, ["knoll_plate", "inner_plate"]
		)
		LayoutTerrain.cut(stage, -8, -28, 8, -25)
		VariantKit.plate(stage, "exit_board", Vector3i(2, 1, -22))
		VariantKit.support(stage, ["exit_board"], "対岸の橋を支える")
		var exit := VariantKit.latched_bridge(
			stage, "exit_path", Vector2i(1, -28), Vector2i(3, 4), 1, ["knoll_plate", "exit_board"]
		)
		exit.require_all = true
		VariantKit.hint(stage, Vector3(1.5, 1, -23.5), "push", "D", "転送先の石を東へ。小山の子が板を支えてくれる")
	else:
		VariantKit.hint(stage, Vector3(-0.5, 1, 7.5), "range", "右クリック", "石二つをいっしょに進めるか、東の石と小山の子で")


## 7-6: 祭りと既存の鐘・時限門を保ち、空、川、塔、突風、最後の門の順に合流する。
static func festival(stage: StageDef) -> void:
	_air(stage, 12)
	_river(stage, 0, -24, 18)
	_tower(stage, -45)
	stage.checkpoints.append(Vector3(-5.5, 0, -22.5))
	stage.checkpoints.append(Vector3(14.5, 0, -37.5))
