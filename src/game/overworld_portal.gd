class_name OverworldPortal
extends Node3D
## 広場のワープの門（ポータル）。F で入る場所は StageDef.EntranceSpec が決め、これは見た目だけ。
## - 開いている門: 空色の渦が回る（アニメーション「swirl」）。上に番号・名前・目安時間・F の文字
## - 閉じている門: 渦を灰色にして止める。「まだ開いていない」
## - クリアした門: てっぺんに金色の花の印（ClearedMark）
## - 上の文字は、カメラが近いと大きくなりすぎないように、LABEL_FULL_AT より近いと画面での大きさを止め
##   （近づくほど小さく描く）、LABEL_FADE_FROM より近いと薄くして消す（戻った直後・門のそばを通ったとき）。
##   LABEL_FAR_FADE_FROM より遠い門の文字も薄くして消す（読めない小さな文字を広場に散らかさない）
## - 広場では PortalLabels が文字の出し方（label_mode）を決める: 近い門・狙った門の 1 つだけが全部（番号・名前・
##   目安時間・クリア済み）、ほかは番号だけ、遠い門は何も出さない。文字どうしは重ねない（docs/adr/0025）
## - 柱に当たり判定（箱 2 つ。OverworldDressing が置物と同じ体に足す）。門の中（入口の箱）は通れる
## モデルは art/scripts/build_overworld.py の portal_arch。

## 門の上の文字の出し方（PortalLabels が決める）
enum LabelMode { FULL, SHORT, HIDDEN }

const MODEL := "portal_arch"
const LABEL_HEIGHT: float = 3.55
const DIM_SWIRL := Color("#a9a39a")
const DIM_GLOW := Color("#8f8a83")
## カメラからこのきょりより近いと、文字の画面での大きさをこのきょりのときのままにする。
const LABEL_FULL_AT: float = 8.0
## カメラからこのきょりより近いと文字を薄くし、LABEL_GONE_AT で消す。
const LABEL_FADE_FROM: float = 3.5
const LABEL_GONE_AT: float = 2.0
## カメラからこのきょりより遠いと文字を薄くし、LABEL_FAR_GONE_AT で消す。遠くの門の文字は数ピクセルの
## 読めない線になり、広場じゅうに散らばって見えた（2026-11-22 の通し）。門そのものは見えている。
const LABEL_FAR_FADE_FROM: float = 24.0
const LABEL_FAR_GONE_AT: float = 32.0
## 次に遊ぶ門（W1）の光の柱。色は夕日（選択の色）。門の上の文字より上から立て、カメラから 3 m で消え、9 m ではっきり。
const NEXT_BEAM_HEIGHT: float = 16.0
const NEXT_BEAM_BASE: float = 4.6
const NEXT_BEAM_TINT := Color("#f09a45")
const NEXT_BEAM_FADE_NEAR: float = 3.0
const NEXT_BEAM_FADE_FAR: float = 9.0

## 番号だけの文字の大きさと、消えるきょり
const SHORT_FONT_SIZE := 30
const FULL_FONT_SIZE := 40
const SHORT_FAR_FADE_FROM: float = 18.0
const SHORT_FAR_GONE_AT: float = 26.0
## 柱の当たり判定（門の節の中の位置。モデルを半回転させた後。OverworldDressing が使う）
const PILLAR_SIZE := Vector3(0.5, 2.4, 0.45)
const PILLAR_X := 1.02
const PILLAR_Z := -0.55

var spec: OverworldLayout.PortalSpec
var label_mode: LabelMode = LabelMode.FULL
## PortalLabels が文字を決めている（自分では毎フレーム合わせない）
var managed: bool = false
## 寄り道のワールドの入口（まだステージが無い）なら、その名前
var teaser_title: String = ""
var label: KeyLabel3D

var _model: Node3D


func setup_portal(p_spec: OverworldLayout.PortalSpec) -> void:
	spec = p_spec
	name = "Portal_%s" % spec.stage_id
	position = spec.position
	rotation.y = spec.facing - PI


func setup_teaser(t: OverworldLayout.TeaserSpec) -> void:
	teaser_title = t.title
	name = "Teaser_%s" % t.title
	position = t.position
	rotation.y = t.facing - PI


func _ready() -> void:
	_build_look()


## 開き方が変わったら、見た目を作り直す（寄り道のワールドの入口を見つけたとき）。
func refresh() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_build_look()


func _build_look() -> void:
	_model = ModelLibrary.instantiate(MODEL)
	# モデルの正面（Blender の +Y）は -Z。南（+Z）から近づくので半回転させる
	_model.rotation.y = PI
	add_child(_model)
	var mark := _model.find_child("ClearedMark", true, false) as Node3D
	if mark != null:
		mark.visible = is_cleared()
	if is_open():
		var rig := RigAnimator.new(_model)
		if rig.has(&"swirl"):
			rig.player.get_animation(&"swirl").loop_mode = Animation.LOOP_LINEAR
			rig.play(&"swirl")
	else:
		ModelLibrary.tint_material(_model, "SwirlDeep", DIM_SWIRL)
		ModelLibrary.tint_material(_model, "SwirlLight", DIM_SWIRL.lightened(0.2))
		ModelLibrary.tint_material(_model, "PortalGlow", DIM_GLOW)
		_unlit(_model)
	label = PrototypeIsland.add_label(self, Vector3(0.0, LABEL_HEIGHT, 0.0), caption())
	label.fit_to_camera = false  # 遠くでも消す門の決まり（fit_label）で描く
	var mode := label_mode
	label_mode = LabelMode.FULL
	set_label_mode(mode)
	if spec != null and spec.next:
		_add_next_beam()


## 次に遊ぶ門の光の柱（巣の柱と同じ柔らかい柱。遠くからはっきり、門のそばでは消える。docs/w1-teaching.md）。
func _add_next_beam() -> void:
	var beam := LightColumn.make(
		"NextBeam",
		Color(NEXT_BEAM_TINT, 0.45),
		0.45,
		0.2,
		NEXT_BEAM_HEIGHT,
		NEXT_BEAM_FADE_NEAR,
		NEXT_BEAM_FADE_FAR
	)
	# 門と門の上の文字を隠さないよう、文字の上から立てる
	beam.position.y = NEXT_BEAM_BASE + NEXT_BEAM_HEIGHT * 0.5
	add_child(beam)


## 次に遊ぶ門の光の柱があるか（テスト用）。
func has_next_beam() -> bool:
	return get_node_or_null(^"NextBeam") != null


## 文字の出し方を変える（同じなら何もしない）。
func set_label_mode(mode: LabelMode) -> void:
	if mode == label_mode or label == null:
		label_mode = mode
		return
	label_mode = mode
	label.template = short_caption() if mode == LabelMode.SHORT else caption()
	label.font_size = SHORT_FONT_SIZE if mode == LabelMode.SHORT else FULL_FONT_SIZE
	if mode == LabelMode.HIDDEN:
		label.visible = false


## 番号だけの文字（遠くの門・近くに別の門があるとき）。
func short_caption() -> String:
	return spec.label if spec != null else teaser_title


func _process(_delta: float) -> void:
	if managed or label == null or not is_inside_tree():
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	fit_label(cam.global_position.distance_to(label.global_position))


## カメラとのきょりに合わせて、文字の大きさと濃さを決める（テストからも呼ぶ）。
func fit_label(distance: float) -> void:
	if label_mode == LabelMode.HIDDEN:
		label.visible = false
		return
	label.scale = Vector3.ONE * clampf(distance / LABEL_FULL_AT, 0.05, 1.0)
	var alpha := clampf((distance - LABEL_GONE_AT) / (LABEL_FADE_FROM - LABEL_GONE_AT), 0.0, 1.0)
	var far_from := LABEL_FAR_FADE_FROM if label_mode == LabelMode.FULL else SHORT_FAR_FADE_FROM
	var far_gone := LABEL_FAR_GONE_AT if label_mode == LabelMode.FULL else SHORT_FAR_GONE_AT
	var far := (far_gone - distance) / (far_gone - far_from)
	alpha = minf(alpha, clampf(far, 0.0, 1.0))
	label.modulate.a = alpha
	label.outline_modulate.a = 0.95 * alpha
	label.visible = alpha > 0.0


func is_open() -> bool:
	return spec != null and spec.open


func is_cleared() -> bool:
	return spec != null and spec.cleared


## 門の上に浮かべる文字。
func caption() -> String:
	if spec == null:
		return "寄り道のワールド\n%s（準備中）" % teaser_title
	var head := "%s %s%s" % [spec.label, spec.title, "（むずかしい）" if spec.hard else ""]
	if not spec.open:
		return "%s\nまだ開いていない" % head
	var lines := "%s\n目安 %d 分・%s" % [head, spec.target_minutes, InputMode.token(&"interact")]
	if spec.cleared:
		lines += "\nクリア済み"
	if spec.next:
		lines = ("はじめはここから\n" if spec.first else "つぎはここ\n") + lines
	return lines


## 閉じた門は光らせない（灰色の渦が光ると、開いているように見える）。
static func _unlit(root: Node) -> void:
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		for i in mesh_instance.mesh.get_surface_count():
			var tinted := mesh_instance.get_surface_override_material(i) as StandardMaterial3D
			if tinted != null:
				tinted.emission_enabled = false
