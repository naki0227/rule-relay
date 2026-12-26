class_name StageMazes
extends RefCounted
## 立体迷路に作り替えたステージ。src/stages/mazes/<stage_id>.gd を置くだけで、ソロの配置がそれに替わる
## （1 ステージ 1 ファイルで完結させ、並行の作業が共有の一覧でぶつからないようにする）。
##
## ファイルに要るもの: static func build(stage: StageDef) -> void と、const GUIDE（ヒント欄の一文。答えは書かない）。
## 協力の配置も作ったら const COOP := true を足す（build の中で VariantKit.coop(stage) を見て分ける）。

const DIR := "res://src/stages/mazes/"

static var _scripts: Dictionary[String, GDScript] = {}


static func script_for(stage_id: String) -> GDScript:
	if not _scripts.has(stage_id):
		var path := DIR + stage_id + ".gd"
		_scripts[stage_id] = load(path) as GDScript if ResourceLoader.exists(path) else null
	return _scripts[stage_id]


static func has_maze(stage_id: String, solo: bool) -> bool:
	var script := script_for(stage_id)
	return script != null and (solo or script.get_script_constant_map().get("COOP", false))


static func guide(stage_id: String) -> String:
	var script := script_for(stage_id)
	return "" if script == null else str(script.get_script_constant_map().get("GUIDE", ""))


static func build(stage: StageDef) -> void:
	script_for(stage.stage_id).call("build", stage)
