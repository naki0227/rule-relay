class_name CloudCorridor
extends RefCounted
## 港の時の鐘で往復台を動かす。中の雲でジャンプを取り、鐘の雲へは
## 自分で跳ぶか往復台を使う。子には移動とジャンプを貸して見張り岩へ導く。
## 木の実の時限鐘か発射台の鐘から橋を架け、子の到達と全員の合流でクリア。

const ID := "w3_cloud_corridor"
## 願いの動物の高い岩（雲の北の縁、高さ 5。東へ 1 段ずつ）と、その北の空に立つ鐘の柱（高さ 5。雲から 2 マス
## 離す。岩のてっぺんからは触って届き、雲の地面からは届かない）。
## 2026-11-30 本人の判断（報告書 F18）: 岩と柱を 6 から 5 へ 1 段低くした。高さ 6 の岩の上の動物へは、橋のたもと
## から「投げる」の届き方で狙える向きが無かった（見上げの上限 30 度で届かない）。柱は低くした分だけ北へ 1 マス
## 離した（同じ高さの雲の地面から胸まで 4 m を超えるように。木の実は同じ高さを約 6 m 飛ぶので届く）。
## 生き物は 1 マス進むのに 1.2 秒より長くかかると別の道を探すので、高い壁を一度に登らせない（段は 1 ずつ）。
## 鐘の上も「立てる高さ」に数えるので、柱が雲につながっていると、登る動物は岩より柱を目指してしまう。
const PERCH := Vector2i(-1, -14)
const PERCH_TOP := 5
const SKY_PILLAR_Z := -17
const SKY_BELL := Vector3(-0.5, 5.0, -16.5)
const HARBOR_BELL := Vector3(-3.5, 1.0, 5.5)
const FAR_BELL := Vector3(12.5, 1.0, -11.5)


static func build() -> StageDef:
	var def := CampaignKit.base(ID, "雲の回廊", 15)
	def.set_loadout_for_all(CampaignKit.no_jump_loadout())
	var m := IslandMap.blank(Vector2i(-8, -31), 24, 43)
	m.fill(-6, 4, 6, 10, 1)
	m.fill(-6, -6, 6, -1, 1)
	m.fill(9, -3, 10, 8, 1)
	m.fill(-6, -14, 6, -9, 1)
	for step in PERCH_TOP - 2:
		m.fill(PERCH.x - 3 + step, PERCH.y, PERCH.x - 3 + step, PERCH.y, 2 + step)
	m.fill(PERCH.x, PERCH.y, PERCH.x, PERCH.y, PERCH_TOP)
	m.fill(PERCH.x, SKY_PILLAR_Z, PERCH.x, SKY_PILLAR_Z, PERCH_TOP)
	# 岩の東どなりの雲を 1 マス欠く（そこに立つと、低くした柱の鐘まで胸から 4 m ぎりぎりだった）
	m.fill(PERCH.x + 1, PERCH.y, PERCH.x + 1, PERCH.y, -1)
	m.fill(11, -13, 13, -10, 1)
	m.fill(-6, -30, 6, -25, 1)
	m.fill(-3, -27, 3, -27, 3)
	var goal := OpenIslands.goal_hollow(m, -2, -29, 2, -28)
	def.terrain_boxes = m.boxes()
	var fwd_back: Array[RuleAction.Kind] = [RuleAction.Kind.FORWARD, RuleAction.Kind.BACK]
	var back_fwd: Array[RuleAction.Kind] = [RuleAction.Kind.BACK, RuleAction.Kind.FORWARD]
	var on_bell := TriggerMode.Kind.SIGNAL
	CampaignKit.shuttle(def, "harbor_south", Vector3i(-3, 0, 3), fwd_back, on_bell)
	CampaignKit.shuttle(def, "harbor_north", Vector3i(-3, 0, 0), back_fwd, on_bell)
	CampaignKit.shuttle(def, "cloud_shuttle", Vector3i(3, 0, -7), fwd_back)
	var launcher := StageDef.BlockSpec.new("launcher", Vector3i(5, 1, -13))
	launcher.launcher_direction = Vector3i(1, 0, 0)
	def.blocks.append(launcher)
	def.bells = [StageDef.BellSpec.new("far_bell", FAR_BELL)]
	def.mechanisms.timed_bells = [
		MechanismSpecs.TimedBellSpec.new("harbor_bell", HARBOR_BELL, 8.0),
		MechanismSpecs.TimedBellSpec.new("sky_bell", SKY_BELL, 6.0),
	]
	CampaignKit.bridge(
		def,
		"sky_bridge",
		Vector2i(1, -24),
		Vector2i(2, 10),
		1,
		PackedStringArray(["sky_bell", "far_bell"])
	)
	CampaignKit.wish_creature(
		def, "cloud_wish", Vector3(-5.5, 1.0, -13.5), Creature.MODEL_WISH, [], "木の実"
	)
	CampaignKit.item(def, RuleAction.Kind.JUMP, Vector3(-4.5, 1.0, -3.5))
	CampaignKit.item(def, RuleAction.Kind.JUMP, Vector3(4.5, 1.0, -26.5))
	def.spawn_points = CampaignKit.spawns(Vector3(0.0, 1.0, 8.5))
	def.checkpoints = [Vector3(0.5, 1.0, -3.5), Vector3(2.5, 1.0, -10.5), Vector3(-4.5, 1.0, -26.5)]
	def.clear_condition = CampaignKit.clear_with(
		goal, {"cloud_wish": CampaignKit.perch_box(PERCH, PERCH_TOP)}
	)
	return def
