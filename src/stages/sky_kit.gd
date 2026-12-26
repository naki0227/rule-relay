class_name SkyKit
extends MazeKit
## 空と風（W3）の立体迷路の地形の道具。浮き島・海食崖・とい（舟の通る溝）・鐘で跳ねる段。
## 箱を積むだけだと四角く見えるので、輪かくを丸くして、縁を少しだけ波うたせる。


## 丸い浮き島。上面は平らで立つ高さ top、腹は真ん中ほど深い（いちばん深い所で depth）。
func isle(cx: int, cz: int, rx: int, rz: int, top: int, depth: int, kind := "rock") -> void:
	for x in range(cx - rx, cx + rx + 1):
		for z in range(cz - rz, cz + rz + 1):
			var out := _out(x - cx, z - cz, rx, rz, cx * 3 + cz * 7 + top)
			if out <= 1.0:
				# 腹の深さは 2 マス刻み（箱の数を増やしすぎない）
				var belly := 1 + 2 * roundi(float(depth - 1) * sqrt(1.0 - out) * 0.5)
				fill(x, top - belly, z, x, top - 1, z, kind)


## 丸い崖。足もと y0 から、立つ高さ top まで。縁の shoulder マスは段になって低い（0 なら切り立つ）。
func crag(
	cx: int, cz: int, rx: int, rz: int, y0: int, top: int, shoulder := 0, kind := "rock"
) -> void:
	for x in range(cx - rx, cx + rx + 1):
		for z in range(cz - rz, cz + rz + 1):
			var out := _out(x - cx, z - cz, rx, rz, cx * 5 + cz * 3)
			if out > 1.0:
				continue
			var inside := (1.0 - sqrt(out)) * float(mini(rx, rz))
			var low := maxi(0, shoulder - floori(inside)) * 3
			fill(x, y0, z, x, maxi(y0, top - 1 - low), z, kind)


## だ円の外へどれだけ出ているか（1 で縁）。角度で少しだけ波うつ。
static func _out(dx: int, dz: int, rx: int, rz: int, seed_value: int) -> float:
	var a := atan2(float(dz), float(dx))
	var wave := 1.0 + 0.06 * sin(a * 3.0 + seed_value) + 0.05 * sin(a * 5.0 + seed_value * 1.7)
	var u := float(dx) / (float(rx) + 0.35)
	var v := float(dz) / (float(rz) + 0.35)
	return (u * u + v * v) / (wave * wave)


## 舟（往復足場）の通るとい。floor_y は舟のいるマス。両わきの縁は、舟の上面より 1 段高い。
## 先に全部のといを置いてから trough_cut で中を掘る（交わる所の縁を消すため）。
func trough(x0: int, z0: int, x1: int, z1: int, floor_y: int) -> void:
	fill(x0 - 1, floor_y - 1, z0 - 1, x1 + 1, floor_y + 1, z1 + 1)


func trough_cut(x0: int, z0: int, x1: int, z1: int, floor_y: int) -> void:
	carve(x0, floor_y, z0, x1, floor_y + 3, z1)


## 高さ 2 の大きな段を levels 段。どの段も、奥のマスに鐘で跳ねる台がある（跳べなくても上がれる）。
## at は最初の台のマス（床の高さ from）。段は dir へ続き、1 段の奥行きは 2、幅は width（台は真ん中）。
func bell_steps(
	stage: StageDef, key: String, at: Vector2i, dir: Vector2i, from: int, levels: int, width := 3
) -> void:
	var side := Vector2i(absi(dir.y), absi(dir.x)) * (width / 2)
	for i in range(1, levels + 1):
		var a := at + dir * (2 * i - 1)
		var b := a + dir
		step(
			mini(a.x, b.x) - side.x,
			mini(a.y, b.y) - side.y,
			maxi(a.x, b.x) + side.x,
			maxi(a.y, b.y) + side.y,
			from + 2 * i,
			mini(from, 0) - 1,
			5
		)
	for i in levels:
		var spot := at + dir * (2 * i)
		var pad := lift(stage, "%s_%d" % [key, i], spot.x, spot.y, from + 2 * i)
		pad.color = CampaignKit.SIGNAL_COLOR
		pad.tokens.append(
			StageDef.TokenSpec.new(RuleAction.Kind.JUMP, false, TriggerMode.Kind.SIGNAL)
		)


## 地形の無い所に、上面が立つ高さ top の細い柱（下の島から立つ足）。
func leg(x0: int, z0: int, x1: int, z1: int, y0: int, top: int) -> void:
	for x in range(x0, x1 + 1):
		for y in range(y0, top):
			for z in range(z0, z1 + 1):
				if not solid(Vector3i(x, y, z)):
					fill(x, y, z, x, y, z)


static func timed_bell(stage: StageDef, key: String, at: Vector3, seconds: float) -> void:
	stage.mechanisms.timed_bells.append(MechanismSpecs.TimedBellSpec.new(key, at, seconds))


## 岩の中を回るらせんの道。中心 (cx, cz)、内と外の半径 r0〜r1。from の高さで向き start（ラジアン。
## 0 = 東、PI / 2 = 南、PI = 西）から始まり、1 周で 8 上がって to で終わる。段の高さは 1。
func helix(cx: int, cz: int, r0: float, r1: float, start: float, from: int, to: int) -> void:
	var reach := ceili(r1)
	for x in range(-reach, reach + 1):
		for z in range(-reach, reach + 1):
			var r := sqrt(float(x * x + z * z))
			if r < r0 or r > r1:
				continue
			var turn := fposmod(atan2(float(z), float(x)) - start + PI / 8.0, TAU) / TAU
			var y := from + floori(turn * 8.0)
			while y <= to:
				carve(cx + x, y, cz + z, cx + x, y + 3, cz + z)
				y += 8
