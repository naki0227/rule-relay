class_name MeadowLayouts
extends RefCounted
## W1: ひとつの力を、どこに貸して誰に戻すか。全編を通常の移動・ジャンプ・手渡しで通せる。

const J := RuleAction.Kind.JUMP
const R := TriggerMode.Kind.REPEAT


## 1-1: 最初の地形・案内は残し、二枚目の同高台で単発の自動返却を利用する。
static func intro(stage: StageDef) -> void:
	var m := IslandMap.blank(Vector2i(-11, -20), 23, 34)
	m.fill(-5, -5, 5, 6, 0)
	m.fill(-5, -10, 5, -6, 2)
	m.fill(-5, -16, 5, -11, 4)
	# Low field wings never reach either climb or join the co-op split.
	m.fill(-9, 0, -6, 8, 0)
	m.fill(6, 1, 9, 7, 0)
	m.fill(-8, 7, -1, 10, 0)
	m.fill(1, 7, 8, 10, 0)
	m.fill(-9, 1, -9, 7, 1)
	m.fill(9, 2, 9, 6, 1)
	m.fill(-5, -18, 5, -17, 4)
	m.fill(-5, -19, -3, -18, 5)
	m.fill(3, -19, 5, -18, 5)
	SpatialLandmarks.corn_row(stage, Vector3(-8.5, 1, 2.5), Vector3.BACK, 5)
	SpatialLandmarks.corn_row(stage, Vector3(9.5, 1, 2.5), Vector3.BACK, 5)
	stage.blocks.clear()
	if VariantKit.coop(stage):
		m.fill(0, -5, 0, 6, -1)
		VariantKit.banks(stage, Vector3(-0.5, 0, 2.5), Vector3(1.5, 0, 2.5))
		stage.loadouts = [VariantKit.moves([J]), VariantKit.moves()]
		CampaignKit.lift(stage, m, Vector2i(1, -5), "lift")
		# Sで南へ1マス押す。支持床へ落ちて西の0→1→2をつなぐ。
		CampaignKit.stone(stage, "west_step", Vector3i(-2, 2, -6))
		stage.checkpoints = [Vector3(-2.5, 2, -7.5)]
		VariantKit.hint(stage, Vector3(-0.5, 0, -4.5), "lend", "左クリック", "向こうの台で仲間を上げよう")
		VariantKit.hint(stage, Vector3(-1.5, 2, -6.5), "push", "左クリック", "石にSを渡して道を作ろう")
	else:
		m.fill(-2, -1, 2, 0, 1)
		CampaignKit.lift(stage, m, Vector2i(0, -5), "lift")
		stage.checkpoints.append(Vector3(-2.5, 2, -7.5))
	CampaignKit.lift(stage, m, Vector2i(0, -10), "relay_lift")
	var goal := OpenIslands.goal_hollow(m, -2, -15, 2, -14)
	stage.terrain_boxes = m.boxes()
	stage.clear_condition = ClearCondition.all_at_goal(goal)
	VariantKit.hint(stage, Vector3(0.5, 2, -8.5), "lend", "左クリック", "戻ったジャンプを次の台へ")


## 1-2: 一つだけのJを北口で二度使う。繰り返しのまま乗ってから回収しても、
## 先に取って単発に替えてもいい。一番上は最初の台の重ね跳びから離している。
static func relay(stage: StageDef) -> void:
	_plain(stage)
	var m := IslandMap.blank(Vector2i(-15, -23), 30, 40)
	m.fill(-7, -2, 7, 7, 0)
	m.fill(-7, -7, 1, -3, 2)
	m.fill(-7, -11, 7, -8, 2)
	m.fill(0, -19, 7, -13, 4)
	m.fill(2, -12, 6, -12, 2)
	# Farm floor below; the raised western apron belongs to the first J relay height.
	m.fill(-12, 1, -8, 10, 0)
	m.fill(-11, 8, 5, 13, 0)
	m.fill(-9, 14, 1, 15, 0)
	m.fill(-10, 8, -9, 12, 1)
	m.fill(-7, 8, -6, 12, 1)
	m.fill(-12, -7, -8, -4, 2)
	m.fill(-11, -9, -8, -8, 2)
	m.fill(-12, -9, -12, -8, 3)
	SpatialLandmarks.corn_row(stage, Vector3(-9.5, 1, 8.5), Vector3.BACK, 5)
	SpatialLandmarks.corn_row(stage, Vector3(-6.5, 1, 8.5), Vector3.BACK, 5)
	var first := CampaignKit.lift(stage, m, Vector2i(-4, -2), "bouncer")
	first.tokens.append(StageDef.TokenSpec.new(J, false, R))
	CampaignKit.stone(stage, "turn_lift", Vector3i(4, 2, -9))
	stage.spawn_points = CampaignKit.spawns(Vector3(-3.5, 0, 5.5))
	if not VariantKit.coop(stage):
		stage.spawn_points[0] = Vector3(-2.5, 0, 10.5)
	stage.checkpoints = [Vector3(-4.5, 0, 1.5), Vector3(1.5, 2, -9.5)]
	if VariantKit.coop(stage):
		# 先行役は最初から東棚。下の仲間が持つ唯一のJとは、向かい合う縁で交換できる。
		# 東棚から南西へは段を降りられるので、役を入れ替えても詰まない。
		# 4人目でも北の石 turn_lift の上から出現しないよう、隣の列に立つ。
		VariantKit.banks(stage, Vector3(-4.5, 0, 3.5), Vector3(3.5, 2, -9.5))
		VariantKit.hint(stage, Vector3(3.5, 2, -10.5), "lend", "左クリック", "北の石を寄せよう。登ったら下に跳ぶ力を返せる")
	VariantKit.hint(stage, Vector3(-3.5, 0, -1.5), "recall", "F", "はねる台から一つだけの跳ぶ力を取れる")
	VariantKit.hint(stage, Vector3(-3.5, 2, -4.5), "recall", "F", "台に残った跳ぶ力を、向こうの棚まで持っていこう")
	VariantKit.hint(
		stage, Vector3(4.5, 2, -10.5), "lend", "左クリック", "石を北へ寄せると、一段ずつ登れる。離れたまま跳ばせる手もある"
	)
	_finish(stage, m, OpenIslands.goal_hollow(m, 1, -18, 6, -16))


## 1-3: 手元のJと生き物のJをやりくりする。浜側の石は下から一段、上の石は受け棚へ
## 寄せてから南向き。人が先に登っても二段の崖のままではどうぶつは動けない。
static func steps(stage: StageDef) -> void:
	_plain(stage, false)
	var m := IslandMap.blank(Vector2i(-15, -20), 31, 36)
	m.fill(-8, 0, 8, 8, 0)
	m.fill(-8, -6, 8, -1, 2)
	m.fill(-6, -15, 6, -9, 4)
	m.fill(3, -8, 6, -7, 2)
	# 動物用の折り返し。中央は谷、丸い谷の西だけが動物と走者の共有レーン。
	m.fill(-7, -9, -4, -7, 2)
	m.fill(-6, -9, -6, -9, 4)
	m.fill(-5, -14, -4, -13, 5)
	# Working court on the shore, a separate turnout at each of the original clinches.
	m.fill(-12, 1, -9, 10, 0)
	m.fill(-10, 9, 5, 13, 0)
	m.fill(-8, 14, 2, 14, 0)
	m.fill(-12, 5, -12, 10, 1)
	m.fill(9, -5, 12, -2, 2)
	m.fill(11, -5, 12, -3, 3)
	m.fill(7, -15, 11, -11, 4)
	m.fill(10, -15, 11, -14, 5)
	SpatialLandmarks.corn_row(stage, Vector3(-11.5, 1, 5.5), Vector3.BACK, 6)
	SpatialLandmarks.model(stage, "decor_bloom", Vector3(10.5, 5, -14.5))
	CampaignKit.lift(stage, m, Vector2i(4, 0), "shore_lift")
	CampaignKit.lift(stage, m, Vector2i(4, -8), "terrace_lift")
	CampaignKit.stone(stage, "stone_low", Vector3i(-4, 2, -1))
	# 石を側面へ押すと谷に落とす。南へ一段落とすなら、低い受け棚へ寄せてから。
	CampaignKit.stone(stage, "stone_high", Vector3i(-3, 4, -9))
	m.fill(-5, -9, -4, -9, 4)
	stage.creatures[0].position = Vector3(-3.5, 0, 3.5)
	stage.creatures[0].wish_text = "谷の向こうの巣まで、ひと段ずつ登りたい"
	stage.spawn_points = CampaignKit.spawns(Vector3(-1, 0, 5.5))
	if not VariantKit.coop(stage):
		stage.spawn_points[0] = Vector3(-1.5, 0, 11.5)
	stage.checkpoints = [Vector3(4.5, 0, 3.5), Vector3(5.5, 2, -5.5)]
	if VariantKit.coop(stage):
		# 上組は石を落とす担当。下組はJを借りてから必要に応じて上の組へ渡す。
		VariantKit.banks(stage, Vector3(-2.5, 0, 4.5), Vector3(3.5, 2, -4.5), Vector3.RIGHT)
	VariantKit.hint(stage, Vector3(-2.5, 0, 3.5), "recall", "F", "どうぶつから跳ぶ力を借りられる。巣へ行くときは返そう")
	VariantKit.hint(stage, Vector3(-2.5, 0, 0.5), "push", "左クリック", "石を手前に落とせば、どうぶつにも登れる一段になる")
	VariantKit.hint(stage, Vector3(-3.5, 4, -10.5), "push", "左クリック", "次の石は西へ寄せてから手前へ。真下は谷だよ")
	var goal := AABB(Vector3(2, -0.1, 3), Vector3(5, 3, 3))
	# 広げた畑の小山は、動物の行き先にしない
	stage.terrain_boxes = []
	stage.annex(
		[[Vector3i(-12, 0, 5), Vector3i(-12, 0, 10)], [Vector3i(10, 0, -15), Vector3i(12, 0, -3)]]
	)
	stage.terrain_boxes = m.boxes()
	stage.clear_condition = CampaignKit.clear_with(goal, {"critter": OpenIslandsW1.STEPS_NEST})


## 1-4: 自分が溝を跳ぶだけでは届かないひなの道。東は一列、西は二列。
## 東は両岸のどちらの金縁からでも、西は両岸から一つずつ削ってつなげる。
static func path(stage: StageDef) -> void:
	_plain(stage, false)
	var m := IslandMap.blank(Vector2i(-15, -19), 31, 33)
	m.fill(-8, 0, 8, 7, 0)
	m.fill(-7, -6, 7, -1, 2)
	m.fill(-7, -8, 7, -7, 1)
	m.fill(-7, -15, 7, -9, 3)
	m.fill(3, -8, 7, -8, 3)  # 東だけ幅一つ。ひなは 2→1→3 をそのまま渡れない。
	m.fill(-1, -14, 0, -13, 4)
	m.fill(-1, -8, 2, -5, -1)  # 真ん中に直進線を作れない。東と西が見分けられる。
	m.fill(8, -11, 9, 2, 0)  # 借りずに東から作業する低い足場。
	# Long east-side trench bench and a separate elevated orchard on the north bank.
	m.fill(10, -8, 13, 4, 0)
	m.fill(9, 2, 11, 6, 0)
	m.fill(13, -7, 13, 3, 1)
	m.fill(-11, 1, -9, 9, 0)
	m.fill(-10, 8, 2, 11, 0)
	m.fill(-8, 10, -7, 11, 1)
	m.fill(-12, -15, -8, -11, 3)
	m.fill(-12, -15, -11, -13, 4)
	SpatialLandmarks.corn_row(stage, Vector3(13.5, 1, -6.5), Vector3.BACK, 9)
	SpatialLandmarks.model(stage, "tree_round", Vector3(-11.5, 4, -13.5))
	CampaignKit.lift(stage, m, Vector2i(-5, 0), "meadow_lift")
	stage.inlays = [
		Vector3i(-4, 1, -1),
		Vector3i(4, 1, -1),
		Vector3i(-4, 1, -6),
		Vector3i(-4, 2, -9),
		Vector3i(4, 1, -6),
		Vector3i(4, 2, -8),
		Vector3i(7, 1, -1),
		Vector3i(7, 2, -8)
	]
	stage.creatures[0].position = Vector3(-0.5, 0, 3.5)
	stage.creatures[0].wish_text = "金色の石で、溝をひと段ずつ渡らせて"
	stage.spawn_points = CampaignKit.spawns(Vector3(0, 0, 5.5))
	if not VariantKit.coop(stage):
		stage.spawn_points[0] = Vector3(-3.5, 0, 10.5)
	stage.checkpoints = [Vector3(-3.5, 0, 3.5), Vector3(5.5, 2, -3.5)]
	if VariantKit.coop(stage):
		# 向こう組は最初から花畑。手前組が最初の足場とひな、向こう組が溝の落とし口を担当できる。
		VariantKit.banks(stage, Vector3(-1.5, 0, 4.5), Vector3(4.5, 3, -11.5), Vector3.RIGHT)
	VariantKit.hint(stage, Vector3(4.5, 0, 0.7), "ground", "左クリック", "金縁を手前に一つ押すと、崖と地面を一段ずつにできる")
	VariantKit.hint(stage, Vector3(4.5, 2, -5.5), "push", "左クリック", "東は一列。こちらか奥の金縁を溝へ")
	VariantKit.hint(stage, Vector3(-4.5, 2, -5.5), "push", "左クリック", "西は二列。遠い列にも石が必要")
	var goal := AABB(Vector3(3, -0.1, 3), Vector3(5, 3, 3))
	# 広げた畑の小山は、動物の行き先にしない
	stage.terrain_boxes = []
	stage.annex(
		[
			[Vector3i(13, 0, -7), Vector3i(13, 0, 3)],
			[Vector3i(-8, 0, 10), Vector3i(-7, 0, 11)],
			[Vector3i(-12, 0, -15), Vector3i(-8, 0, -11)]
		]
	)
	stage.terrain_boxes = m.boxes()
	stage.clear_condition = CampaignKit.clear_with(goal, {"kit": OpenIslandsW1.PATH_NEST})


## 1-5: ブーツ・手袋・投げるなし。Jを横断に温存するか、台に貸して岩棚を登るか。
## 旗までの谷には橋を残す。東西のどちらの板にも同じ橋を上げられる。
static func hill(stage: StageDef) -> void:
	_plain(stage)
	var m := IslandMap.blank(Vector2i(-16, -28), 33, 44)
	m.fill(-10, -2, 10, 8, 0)
	m.fill(-9, -7, -3, -3, 2)
	m.fill(-9, -15, -3, -8, 4)
	m.fill(4, -17, 10, -11, 4)
	m.fill(4, -25, 10, -22, 4)
	m.fill(5, -5, 10, -3, 1)
	m.fill(5, -8, 10, -6, 2)
	m.fill(5, -10, 10, -9, 3)
	# 東の尾根は素ジャンプの段々。それを歩いても、最後の2段目と橋を直接は作れない。
	m.fill(5, -11, 10, -11, 5)
	m.fill(5, -16, 10, -12, 5)
	m.fill(5, -16, 5, -11, 4)  # 橋からは貸したJなしでも、この下段で旗へ歩ける。
	m.fill(7, -11, 8, -11, 3)
	# Southern saddle fans into the existing east and west faces without adding a stair.
	m.fill(-13, 1, -11, 8, 0)
	m.fill(-13, 9, 12, 12, 0)
	m.fill(-9, 13, 10, 14, 0)
	m.fill(11, 1, 13, 8, 0)
	m.fill(-13, -14, -10, -9, 4)
	m.fill(-13, -14, -12, -12, 5)
	m.fill(11, -15, 13, -13, 5)
	m.fill(13, -15, 14, -14, 6)
	m.fill(-13, 3, -13, 7, 1)
	m.fill(13, 3, 13, 7, 1)
	SpatialLandmarks.corn_row(stage, Vector3(-12.5, 1, 3.5), Vector3.BACK, 5)
	SpatialLandmarks.corn_row(stage, Vector3(13.5, 1, 3.5), Vector3.BACK, 5)
	CampaignKit.lift(stage, m, Vector2i(-6, -2), "hill_lower")
	CampaignKit.lift(stage, m, Vector2i(-6, -7), "hill_upper")
	CampaignKit.lift(stage, m, Vector2i(7, -11), "east_lift")
	VariantKit.plate(stage, "west_socket", Vector3i(-3, 4, -13))
	VariantKit.plate(stage, "east_socket", Vector3i(4, 4, -13))
	CampaignKit.stone(stage, "west_load", Vector3i(-5, 4, -12))
	m.fill(-4, -12, -4, -12, 5)  # 石を横に送るには、高い岩の角を先に回り込む。
	m.fill(4, -14, 4, -14, 5)
	stage.inlays.append(Vector3i(4, 4, -14))
	_safe_bridge(
		stage, "hill_bridge", Vector2i(-2, -15), Vector2i(6, 4), 4, ["west_socket", "east_socket"]
	)
	# どちらの登り口でも、この最後の橋で旗へ渡る。
	_safe_bridge(
		stage, "flag_bridge", Vector2i(5, -21), Vector2i(4, 4), 4, ["west_socket", "east_socket"]
	)
	stage.loadouts = [VariantKit.moves([J]), VariantKit.moves()]
	stage.spawn_points = CampaignKit.spawns(Vector3(0, 0, 4.5))
	if not VariantKit.coop(stage):
		stage.spawn_points[0] = Vector3(-0.5, 0, 10.5)
	stage.checkpoints = [Vector3(-5.5, 0, 2.5), Vector3(-6.5, 4, -10.5)]
	if VariantKit.coop(stage):
		# 尾根側にはJなし。その人は橋を上げ、下の人の到着やJの回収を助けられる。
		VariantKit.banks(stage, Vector3(-5.5, 0, 2.5), Vector3(5.5, 4, -16.5), Vector3.BACK)
	VariantKit.hint(stage, Vector3(-5.5, 0, -0.5), "lend", "左クリック", "西は二つの台。跳ぶ力を毎回取り返す")
	VariantKit.hint(stage, Vector3(8.5, 2, -7.5), "lend", "左クリック", "東の段々は自分で跳び、最後のくぼみだけ台を使う")
	VariantKit.hint(stage, Vector3(-5.5, 4, -12.5), "plate", "左クリック", "岩を北に寄せてから右へ。東の金縁でも同じ橋を支えられる")
	VariantKit.hint(stage, Vector3(4.5, 4, -15.5), "plate", "左クリック", "金縁を手前へ削って、こちらの板から橋を上げる")
	_finish(stage, m, AABB(Vector3(5, 3.9, -24), Vector3(5, 3, 2)))
	VariantKit.support(stage, ["west_socket", "east_socket"], "旗までの橋を支える")


## 1-6: 掘って落とす場所と、上で渡る場所の高さが違う。禁止札・反復台・装備はない。
## 下の板は南橋、上の板は北橋を物理的に支え、片方だけでは渡り板が切れたまま。
static func quarry(stage: StageDef) -> void:
	_plain(stage)
	if not VariantKit.coop(stage):
		QuarryMaze.build(stage)
		return
	var m := IslandMap.blank(Vector2i(-16, -30), 34, 46)
	m.fill(-9, -5, 9, 7, 0)
	m.fill(-9, -12, -2, -6, 2)
	m.fill(0, -10, 9, -6, 2)
	m.fill(-7, -16, 7, -11, 4)
	m.fill(-9, -11, -5, -10, 2)
	m.fill(-6, -27, 5, -23, 4)
	# Three working levels; no ledge projects into the two supported spans.
	m.fill(-13, -2, -10, 8, 0)
	m.fill(-11, 8, 7, 11, 0)
	m.fill(-13, 0, -13, 4, 1)
	m.fill(10, -9, 14, -6, 2)
	m.fill(13, -9, 14, -7, 3)
	m.fill(-12, -16, -8, -13, 4)
	m.fill(-12, -16, -11, -14, 5)
	m.fill(-12, -16, -12, -15, 6)
	m.fill(-6, -29, 5, -28, 4)
	m.fill(-6, -29, -5, -28, 5)
	m.fill(4, -29, 5, -28, 5)
	# 手前の岩の壁を避けて押す。向こうの金縁なら、同じ仕事を一手で済ませられるが上から回る。
	m.fill(-8, -3, -8, -2, 2)
	CampaignKit.stone(stage, "low_load", Vector3i(-8, 0, -1))
	VariantKit.plate(stage, "lower_socket", Vector3i(-6, 0, -3))
	# 土の縁の下に受け床。石の種類を指定せず、どちらでも板の上に止まればよい。
	m.fill(-7, -4, -5, -4, 2)
	stage.inlays.append(Vector3i(-6, 1, -4))
	CampaignKit.lift(stage, m, Vector2i(2, -5), "quarry_lower")
	CampaignKit.lift(stage, m, Vector2i(2, -10), "quarry_upper")
	_post(stage, "quarry_jump", Vector3i(1, 0, 1))
	CampaignKit.stone(stage, "high_load", Vector3i(2, 4, -13))
	CampaignKit.stone(stage, "high_spare", Vector3i(-1, 4, -14))
	VariantKit.plate(stage, "upper_socket", Vector3i(0, 4, -13))
	_safe_bridge(stage, "south_span", Vector2i(-2, -19), Vector2i(4, 3), 4, ["lower_socket"])
	_safe_bridge(stage, "north_span", Vector2i(-2, -22), Vector2i(4, 3), 4, ["upper_socket"])
	stage.spawn_points = CampaignKit.spawns(Vector3(1, 0, 5.5))
	if not VariantKit.coop(stage):
		stage.spawn_points[0] = Vector3(0.5, 0, 9.5)
	stage.checkpoints = [Vector3(3.5, 0, 2.5), Vector3(3.5, 4, -15.5)]
	if VariantKit.coop(stage):
		VariantKit.banks(stage, Vector3(1.5, 0, 4.5), Vector3(4.5, 4, -14.5), Vector3.RIGHT)
	VariantKit.hint(
		stage, Vector3(-5.5, 0, -0.5), "push", "左クリック", "底の板は手前の橋を支える。石を岩の角で曲げるか、向こう側を削ろう"
	)
	VariantKit.hint(stage, Vector3(0.5, 4, -14.5), "plate", "左クリック", "高い板が支えるのは橋の奥。石を一つ残そう")
	VariantKit.hint(stage, Vector3(0.5, 4, -16.2), "plate", "移動", "谷が切れていたら、先に二つの板を見直そう")
	_finish(stage, m, OpenIslands.goal_hollow(m, -4, -26, 3, -24))
	VariantKit.support(stage, ["lower_socket"], "出口の橋を支える")
	VariantKit.support(stage, ["upper_socket"], "出口の橋を支える")


static func _plain(stage: StageDef, remove_animals := true) -> void:
	stage.blocks.clear()
	stage.bells.clear()
	stage.inlays.clear()
	stage.fixed_cells.clear()
	stage.world_items.clear()
	stage.helpers.clear()
	stage.prohibitions.clear()
	stage.start_equipment.clear()
	stage.start_inventory.clear()
	stage.hint_spots.clear()
	stage.set_loadout_for_all(VariantKit.moves())
	if remove_animals:
		stage.creatures.clear()


static func _post(stage: StageDef, key: String, cell: Vector3i) -> void:
	var post := CampaignKit.stone(stage, key, cell)
	post.color = Color(0.85, 0.65, 0.35)
	post.tokens.append(StageDef.TokenSpec.new(J))


static func _finish(stage: StageDef, m: IslandMap, goal: AABB) -> void:
	stage.terrain_boxes = m.boxes()
	stage.clear_condition = ClearCondition.all_at_goal(goal)


## 飛び越しに失敗した人を、床の下にある未復旧の橋に置き去りにしない。
static func _safe_bridge(
	stage: StageDef, key: String, at: Vector2i, span: Vector2i, top: int, sources: PackedStringArray
) -> void:
	var bridge := CampaignKit.bridge(stage, key, at, span, top, sources)
	bridge.cell.y = floori(Tuning.FALL_LIMIT_Y) - 1
	bridge.size.y = top - bridge.cell.y
