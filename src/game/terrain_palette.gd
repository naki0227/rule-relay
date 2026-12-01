class_name TerrainPalette
extends RefCounted
## 地形の色の表（データだけ）。セルの種類 → [暗い方, 明るい方] の 2 色。TerrainMesher は形を作り、色はここから読む。
## ワールドごとの見た目（WorldTheme.terrain）が持つ。既定（default）は 2026-12-01 までの全ワールド共通の色。

## 表のセル（草・土・岩・砂・氷）と土台（base_*）の色。
var colors: Dictionary[String, Array] = {}


static func default() -> TerrainPalette:
	var p := TerrainPalette.new()
	p.colors = {
		"grass": [Color("#84bd5f"), Color("#8dc567")],
		"dirt": [Color("#b88a5c"), Color("#c0936a")],
		"rock": [Color("#b3a48e"), Color("#c1b39c")],
		"sand": [Color("#e6c995"), Color("#eed4a6")],
		"ice": [Color("#cfe9f5"), Color("#dcf0f8")],
		# 土台（上の段は表のセルの種類に合わせた土・砂・岩、下の段は濃い岩）
		"base_dirt": [Color("#a97d52"), Color("#b3885c")],
		"base_sand": [Color("#d2b17c"), Color("#dbbb88")],
		"base_rock": [Color("#a19280"), Color("#ab9c89")],
		"base_deep": [Color("#8c7863"), Color("#96816b")],
	}
	return p


## 既定の色に、overrides（種類 → [暗い方, 明るい方]）を重ねた表。
static func with(overrides: Dictionary) -> TerrainPalette:
	var p := default()
	for kind: String in overrides:
		p.colors[kind] = overrides[kind]
	return p


func is_base(kind: String) -> bool:
	return kind.begins_with("base_") and colors.has(kind)


## kind の色（light なら明るい方）。表に無い種類は岩の色。
func pick(kind: String, light: bool) -> Color:
	var pair: Array = colors.get(kind, colors["rock"])
	return pair[1 if light else 0]
