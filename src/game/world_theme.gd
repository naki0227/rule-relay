class_name WorldTheme
extends RefCounted
## ワールドの見た目のデータ（Node を持たない）。空・日の光・霧・環境光・舞う粒・雲・地面の色。
## 見た目だけで、ルール・当たり判定・台帳を持たない。どの画面も同じ定義から作るので、通信では送らない。
## 組み立ては WorldLook（空・光・霧・粒・雲）と TerrainMesher（地面の色）。どのワールドがどの見た目かは WorldThemes。
## 既定（default）は 2026-12-01 までの全ワールド共通の見た目（docs/adr/0022）。docs/world-variety-plan.md の 3。

var id: String = "default"
var sky_top: Color = Color("#4a90e2")
var sky_horizon: Color = Color("#cde4f3")
var sky_below: Color = Color("#c4def0")
var fog_color: Color = Color("#cfe3f0")
## 島の霧の濃さ（遠くほど空の色へ）。
var fog_density: float = 0.0045
var sun_color: Color = Color(1.0, 0.92, 0.79)
var sun_energy: float = 1.1
## 日の光の向き（ラジアン。x が高さ、y が方角）。低いほど夕方・朝の長い影。
var sun_rotation: Vector3 = Vector3(deg_to_rad(-48.0), deg_to_rad(-35.0), 0.0)
## 環境光に少し混ぜる暖かい色（影を青黒くしない）。
var ambient: Color = Color("#fff0da")
var ambient_energy: float = 0.55
## 舞う粒の色（3 色を粒ごとに混ぜる）。
var mote_tints: Array[Color] = [Color("#fffaf0"), Color("#fde7ee"), Color("#d9efc4")]
## 遠い雲の色と、雲の影側の光り。
var cloud_color: Color = Color("#fbfdff")
var cloud_glow: Color = Color("#dceaf6")
var terrain: TerrainPalette = TerrainPalette.default()


static func default() -> WorldTheme:
	return WorldTheme.new()
