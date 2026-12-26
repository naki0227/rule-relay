class_name MazeAudit
extends RefCounted
## 立体迷路のステージを、遊ばずに地形だけから調べる（tests/integration/test_mazes.gd と tools/capture_maze.gd）。
## 「広さ・高さ・重なった床」と、「仕掛けを何も使わず、自分のジャンプだけで旗へ着けてしまわないか」を見る。
## 着ける範囲は少し広めに見積もる（着けないと出たら、歩きと素のジャンプでは本当に着けない）。

const HEADROOM := 2
const GAP := 4
const DROP := 60

var _solid: Dictionary[Vector3i, bool] = {}
var _floors: Dictionary[Vector2i, PackedInt32Array] = {}


static func measure(stage: StageDef) -> Dictionary:
	return new()._measure(stage)


func _measure(stage: StageDef) -> Dictionary:
	var low := Vector3i.MAX
	var high := Vector3i.MIN
	for box: Array in stage.terrain_boxes:
		var a := box[0] as Vector3i
		var b := box[1] as Vector3i
		low = low.min(a)
		high = high.max(b)
		for x in range(a.x, b.x + 1):
			for y in range(a.y, b.y + 1):
				for z in range(a.z, b.z + 1):
					_solid[Vector3i(x, y, z)] = true
	# 仕掛けの最初の状態（上がっている柱は壁で床、沈んでいる橋は無い）
	for door in stage.mechanisms.doors:
		if not door.inverted:
			for x in door.size.x:
				for y in door.size.y:
					for z in door.size.z:
						_solid[door.cell + Vector3i(x, y, z)] = true
	for block in stage.blocks:
		_solid[block.cell] = true
	for cell in _solid:
		if not _blocked(cell + Vector3i.UP):
			var at := Vector2i(cell.x, cell.z)
			var tops := _floors.get(at, PackedInt32Array()) as PackedInt32Array
			tops.append(cell.y + 1)
			_floors[at] = tops
	var stacked := 0
	for at in _floors:
		if _floors[at].size() > 1:
			stacked += 1
	var reached := _reach(Vector3i(stage.spawn_point(0).floor()))
	var goal := stage.clear_condition.goal_area()
	var at_goal := false
	var highest := -99
	for cell in reached:
		highest = maxi(highest, cell.y)
		at_goal = at_goal or goal.has_point(Vector3(cell) + Vector3(0.5, 0.2, 0.5))
	return {
		"size": high - low + Vector3i.ONE,
		"floor_cells": _count_floors(),
		"stacked_columns": stacked,
		"reached_floors": reached.size(),
		"highest_reached": highest,
		"goal_y": goal.position.y,
		"goal_without_mechanisms": at_goal,
	}


func _count_floors() -> int:
	var total := 0
	for at in _floors:
		total += _floors[at].size()
	return total


func _blocked(feet: Vector3i) -> bool:
	for y in HEADROOM:
		if _solid.has(feet + Vector3i(0, y, 0)):
			return true
	return false


## 足もとのマス（床の 1 つ上）で表した、歩き・1 段の跳び・幅 3 までの走り跳び・飛び降りで着ける床。
func _reach(start: Vector3i) -> Dictionary[Vector3i, bool]:
	var reached: Dictionary[Vector3i, bool] = {}
	var y := start.y
	while y > -10 and not _solid.has(Vector3i(start.x, y - 1, start.z)):
		y -= 1
	var queue: Array[Vector3i] = [Vector3i(start.x, y, start.z)]
	reached[queue[0]] = true
	var head := 0
	while head < queue.size():
		var here := queue[head]
		head += 1
		for dir: Vector2i in CreatureMind.DIRECTIONS:
			for side: int in [0, -1, 1]:
				for step in range(1, GAP + 1):
					var at := Vector2i(here.x, here.z) + dir * step
					at += Vector2i(dir.y, dir.x) * side * mini(step - 1, 2)
					# 跳んだ高さ（足もと +1）に壁があれば、その先へは行けない
					if _blocked(Vector3i(at.x, here.y + 1, at.y)):
						# 天井の低い所は、跳ばずに歩いてなら通れる
						if step == 1 and not _blocked(Vector3i(at.x, here.y, at.y)):
							_visit(reached, queue, at, _landing(at, here.y))
						break
					var landing := _landing(at, here.y + 1)
					if step > 3 and landing > here.y:
						continue
					_visit(reached, queue, at, landing)
	return reached


func _visit(
	reached: Dictionary[Vector3i, bool], queue: Array[Vector3i], at: Vector2i, y: int
) -> void:
	var cell := Vector3i(at.x, y, at.y)
	if y != -99 and not reached.has(cell):
		reached[cell] = true
		queue.append(cell)


func _landing(at: Vector2i, from: int) -> int:
	var best := -99
	for top in _floors.get(at, PackedInt32Array()) as PackedInt32Array:
		if top <= from and top > best and from - top <= DROP:
			best = top
	return best
