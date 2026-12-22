"""広場（オーバーワールド）のモデル: 町とクリアで増える建物 6 種を作る（前のワープの門は 2026-12-02 にやめた。
洞くつの口は地形のセルとゲーム側の CaveMouth。docs/adr/0027）。

    blender -b --factory-startup --python art/scripts/build_overworld.py              # 全部
    blender -b --factory-startup --python art/scripts/build_overworld.py -- house    # 一部（BUILDERS）

方針（docs/art-direction.md・docs/adr/0013）:
- ゆるふわで温かい箱庭。丸い形の部品（palette.py）だけで作り、色は palette.py の定数から取る。
- 原点は足もと、正面は +Y（Godot の -Z）。当たり判定はゲーム側（HubProps の箱・円柱。docs/adr/0025）。
- 風車の羽根（Sails）は「spin」のアニメーションで回る。動く部分は、コードで回さずアニメーションにする
  （2026-11-21 本人の指示）。
- 特定の作品の建物に寄せない。屋根・窓・扉の形は一般的な丸い小屋のもの。
"""

import math
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_assets as base  # noqa: E402
import craft  # noqa: E402
import palette as pal  # noqa: E402
import rig as rigmod  # noqa: E402
from palette import rot  # noqa: E402


def _root(name, children):
    root = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(root)
    for obj in children:
        if obj.parent is None:
            obj.parent = root
    return root


def spin(obj, name, frames, axis_index, turns=1.0):
    """オブジェクトを軸 axis_index（0=X, 1=Y, 2=Z）まわりに一定の速さで回すアクション（NLA に積む）。"""
    obj.rotation_mode = "XYZ"
    obj.animation_data_create()
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    obj.animation_data.action = act
    start = list(obj.rotation_euler)
    obj.keyframe_insert("rotation_euler", frame=1)
    end = list(start)
    end[axis_index] += math.tau * turns
    obj.rotation_euler = end
    obj.keyframe_insert("rotation_euler", frame=frames + 1)
    for curve in rigmod._curves(act):
        for point in curve.keyframe_points:
            point.interpolation = "LINEAR"
    obj.rotation_euler = start
    track = obj.animation_data.nla_tracks.new()
    track.name = name
    track.strips.new(name, 1, act)
    track.mute = True
    obj.animation_data.action = None


# --- 建物 -------------------------------------------------------------------------


PLASTER = "#fbeed6"
FLOWERS = ("#f7c6cf", "#fff3df", "#c7b3ea", "#fbe3bd")


def _door(kit, x, y, w, h, color, z=0.2):
    """アーチの木の扉（正面 +Y）。板 4 枚・枠・真ちゅうの金具・踏み石。"""
    arch = [(w / 2, 0), (w / 2, h - w / 2)]
    arch += [(math.cos(a) * w / 2, h - w / 2 + math.sin(a) * w / 2)
             for a in (math.pi * k / 10 for k in range(1, 10))]
    arch += [(-w / 2, h - w / 2), (-w / 2, 0)]
    stand = rot(90, "X")
    frame = [(px * 1.22, pz * 1.07) for px, pz in arch]
    kit.plate(frame, 0.09, pal.WOOD_DARK, (x, y + 0.05, z), stand, 0.015)
    n = 4
    for k in range(n):
        x0, x1 = -w / 2 + w * k / n, -w / 2 + w * (k + 1) / n
        def top(px):
            return h - w / 2 + math.sqrt(max((w / 2) ** 2 - px * px, 0.0))
        pts = [(x1 - 0.006, 0), (x1 - 0.006, top(x1 - 0.006)), ((x0 + x1) / 2, top((x0 + x1) / 2)),
               (x0 + 0.006, top(x0 + 0.006)), (x0 + 0.006, 0)]
        kit.plate(pts, 0.05, color, (x, y + 0.085, z), stand, 0.008, 0.08)
    for hz in (0.24, 0.62):
        kit.box((w * 0.7, 0.02, 0.045), (x - w * 0.12, y + 0.095, z + h * hz), pal.BRASS_DEEP, 0.008)
    kit.ball(0.032, (x + w * 0.32, y + 0.12, z + h * 0.45), pal.HONEY)
    kit.box((w * 1.5, 0.3, 0.1), (x, y + 0.16, 0.06), pal.STONE, 0.04)
    kit.box((w * 1.25, 0.18, 0.09), (x, y + 0.1, 0.15), pal.STONE, 0.035)


def _window(kit, x, z, r, face):
    """丸い窓（灯り・木の枠・十字の桟・下の花の箱）。face は面の外への移動と回転の行列（局所の正面 +Y）。"""
    faces = kit.special(pal.ellipsoid(kit.bm, r, (0, 0, 0), (1, 0.12, 1), (20, 8)), craft.GLOW)
    faces += kit.ring(r, 0.042, (0, 0.03, 0), pal.WOOD_DARK, 24, 8, rot(90, "X"))
    faces += kit.box((0.03, 0.04, r * 2), (0, 0.035, 0), pal.WOOD_DARK, 0.01)
    faces += kit.box((r * 2, 0.04, 0.03), (0, 0.035, 0), pal.WOOD_DARK, 0.01)
    faces += kit.box((r * 2.3, 0.15, 0.11), (0, 0.1, -r - 0.1), pal.WOOD, 0.03)
    for k in range(7):
        px = (k - 3) * r * 0.32
        for _ in range(3):
            faces += kit.leaf((px + kit.rng.uniform(-0.03, 0.03), 0.1 + kit.rng.uniform(-0.05, 0.06), -r - 0.02),
                              (kit.rng.uniform(-0.6, 0.6), kit.rng.uniform(0, 1), 0.8), 0.13,
                              kit.rng.choice((pal.LEAF, pal.LEAF_DEEP)))
        if k % 2 == 0:
            faces += kit.flower((px, 0.15, -r + 0.03), 0.055, FLOWERS[k // 2 % 4], matrix=rot(-50, "X"))
    kit.move(faces, face, (x, 0, z))


def _ivy(kit, points, leaves, spread=0.09, out=(0, 1, 0)):
    """壁をのぼるつた: 細いつると、外を向いた葉。"""
    kit.tube(points, 0.014, pal.WOOD_DARK, 5)
    pts = [Vector(p) for p in points]
    for _ in range(leaves):
        i = kit.rng.randrange(len(pts) - 1)
        p = pts[i].lerp(pts[i + 1], kit.rng.random())
        p += Vector((kit.rng.uniform(-spread, spread) if abs(out[1]) > 0.5 else 0,
                     kit.rng.uniform(-spread, spread) if abs(out[0]) > 0.5 else 0,
                     kit.rng.uniform(-spread, spread))) + Vector(out) * 0.03
        n = Vector(out) + Vector([kit.rng.uniform(-0.5, 0.5) for _ in range(3)])
        kit.leaf(p, n, kit.rng.uniform(0.1, 0.16), kit.rng.choice((pal.LEAF, pal.LEAF_DEEP, pal.LEAF_LIGHT)))


def _house(file_name, roof_colors, door, seed):
    """家: 石積みの土台・柱と梁の見える漆喰の壁・1 枚ずつの瓦・アーチの扉・花の窓・れんがの煙突・つた。"""
    w, d, wall, rise = 2.0, 1.56, 1.5, 0.92
    over = 0.24

    def build(kit):
        # 土台（石を 1 つずつ）と壁
        hw, hd = w / 2 + 0.03, d / 2 + 0.03
        kit.box((w, d, 0.24), (0, 0, 0.12), pal.STONE_DEEP, 0.02)
        for a, b in (((-hw, hd), (hw, hd)), ((hw, hd), (hw, -hd)), ((hw, -hd), (-hw, -hd)), ((-hw, -hd), (-hw, hd))):
            kit.stone_course(a, b, 0.1, (0.16, 0.2), pal.STONE)
            kit.stone_course(a, b, 0.26, (0.13, 0.13), pal.STONE_DEEP)
        kit.soft(kit.box((w - 0.04, d - 0.04, wall - 0.2), (0, 0, 0.2 + (wall - 0.2) / 2), PLASTER, 0.05, 0))
        # 切妻の三角の壁
        gable = [(-w / 2 + 0.02, 0), (w / 2 - 0.02, 0), (0, rise)]
        kit.soft(kit.plate(gable, d - 0.04, PLASTER, (0, d / 2 - 0.02, wall), rot(90, "X"), 0.01, 0))
        # 柱と梁
        beam = pal.WOOD_DARK
        for x in (-w / 2, w / 2):
            for y in (-d / 2, d / 2):
                kit.box((0.13, 0.13, wall - 0.26), (x * 0.985, y * 0.985, 0.3 + (wall - 0.26) / 2), beam, 0.025)
        for y in (-d / 2, d / 2):
            kit.box((w + 0.12, 0.11, 0.12), (0, y, wall), beam, 0.025)
            kit.box((0.1, 0.09, rise - 0.12), (0, y, wall + rise / 2 - 0.02), beam, 0.02)
            for s in (-1, 1):
                kit.box((0.09, 0.07, 0.62), (s * 0.36, y, wall + 0.24), beam, 0.02, matrix=rot(s * 42, "Y"))
        for x in (-w / 2, w / 2):
            kit.box((0.11, d + 0.1, 0.12), (x, 0, wall), beam, 0.025)
            for s in (-1, 1):
                kit.box((0.06, 0.08, 0.5), (x, s * (d / 2 - 0.2), 0.62), beam, 0.02, matrix=rot(s * -38, "X"))
        # 屋根: 下地の板と、1 枚ずつの瓦
        half = w / 2 + over
        slope = math.atan2(rise, w / 2)
        length = half / math.cos(slope)
        for sx in (-1, 1):
            m = Matrix.Translation((sx * half, 0, wall + rise - half * math.tan(slope) + 0.04)) @ rot(90 if sx > 0 else -90, "Z")
            m = m @ rot(math.degrees(slope), "X")
            under = kit.box((d + over * 2, length, 0.05), (0, length / 2, 0), pal.WOOD, 0.015)
            kit.move(under, m)
            kit.shingle_slope(d + over * 2 + 0.04, length, m, roof_colors)
            for y in (-1, 1):
                trim = kit.box((0.07, length + 0.02, 0.13), (y * (d / 2 + over), length / 2, 0.0), pal.WOOD_LIGHT, 0.02)
                kit.move(trim, m)
        n = 9
        for k in range(n):
            y = -d / 2 - over + (d + over * 2) * (k + 0.5) / n
            m = Matrix.Translation((0, y, wall + rise + 0.09)) @ rot(90, "X")
            faces = pal.capsule(kit.bm, 0.095, (0, 0, -0.13), (0, 0, 0.13), 12)
            kit.paint(kit.move(faces, m), kit.rng.choice(roof_colors), 0.07)
        # 正面: 扉・窓・軒の灯り。妻の丸い明かり取り
        _door(kit, 0.42, d / 2 - 0.02, 0.5, 0.95, door)
        _window(kit, -0.45, 0.98, 0.22, Matrix.Translation((0, d / 2, 0)))
        _window(kit, 0.0, 0.98, 0.2, Matrix.Translation((w / 2, 0, 0)) @ rot(-90, "Z"))
        _window(kit, 0.0, 0.98, 0.2, Matrix.Translation((-w / 2, 0, 0)) @ rot(90, "Z"))
        kit.tube([(0.82, d / 2, 1.42), (0.82, d / 2 + 0.16, 1.44), (0.82, d / 2 + 0.17, 1.34)], 0.014, pal.BRASS_DEEP, 5)
        kit.special(pal.ellipsoid(kit.bm, 0.065, (0.82, d / 2 + 0.17, 1.24), (1, 1, 1.2), (12, 8)), craft.GLOW)
        kit.turn([(0, 1.31), (0.085, 1.31), (0.04, 1.37), (0, 1.38)], pal.BRASS_DEEP, 12, (0.82, d / 2 + 0.17, 0))
        # れんがの煙突
        cx, cy = -0.52, -0.34
        for row in range(6):
            z = 1.86 + row * 0.115
            for k in range(4):
                m = rot(90 * k, "Z")
                off = m @ Vector((0.1, 0.045 if row % 2 else -0.045, 0))
                kit.box((0.13, 0.24, 0.105), (cx + off.x, cy + off.y, z), "#cf9a78", 0.018, 0.12, m)
        kit.box((0.44, 0.44, 0.08), (cx, cy, 2.52), pal.STONE, 0.03)
        kit.turn([(0, 2.54), (0.1, 2.54), (0.085, 2.72), (0.055, 2.72), (0.05, 2.6), (0, 2.6)], pal.CLAY, 14, (cx, cy, 0))
        # つた・足もとの草花
        _ivy(kit, [(-0.93, d / 2 + 0.07, 0.1), (-0.9, d / 2 + 0.08, 0.5), (-0.96, d / 2 + 0.08, 0.95),
                   (-0.86, d / 2 + 0.08, 1.35), (-0.6, d / 2 + 0.08, 1.52)], 60)
        for x, y in ((-0.72, 0.98), (-0.3, 1.0), (0.98, 0.95), (1.12, 0.5), (1.12, -0.45), (-1.12, 0.3)):
            for _ in range(9):
                kit.leaf((x + kit.rng.uniform(-0.12, 0.12), y + kit.rng.uniform(-0.07, 0.07), kit.rng.uniform(0.04, 0.16)),
                         (kit.rng.uniform(-1, 1), kit.rng.uniform(-1, 1), 0.7), 0.16,
                         kit.rng.choice((pal.LEAF, pal.LEAF_DEEP, pal.LEAF_LIGHT)))
            kit.flower((x, y + 0.03, 0.22), 0.07, kit.rng.choice(FLOWERS))

    craft.export_static(file_name, "OwHouse", build, seed)


def build_house():
    _house("ow_house", ("#d98a5c", "#cf7d50", "#e39b6c"), pal.SKY_DEEP, 11)


def build_house_moss():
    _house("ow_house_moss", ("#7f9f6a", "#6f9160", "#93b07a"), "#d9a45a", 12)


def build_house_slate():
    _house("ow_house_slate", ("#7d93b8", "#6e84ab", "#93a7c8"), "#b98f6c", 13)


def build_windmill():
    """風車: 石積みの塔、瓦のとんがり屋根、木の回廊。羽根（Sails）は布を張った格子で、「spin」で回る。"""
    base.reset_scene()
    mats = craft.standard_materials()
    tower = craft.Kit(21)

    def radius(z):
        return 0.96 - 0.085 * z

    tower.soft(tower.turn([(0, 0), (0.9, 0), (radius(0) - 0.05, 0.05), (radius(2.7) - 0.05, 2.72), (0, 2.72)],
                          PLASTER, 28))
    for row in range(3):
        tower.stones_ring(radius(row * 0.2) - 0.06, 0.1 + row * 0.2, (0.2, 0.19), 20 - row, pal.STONE,
                          rot(0, "Z"))
    # 漆喰からのぞく石（ところどころ）
    for _ in range(26):
        a, z = tower.rng.uniform(0, math.tau), tower.rng.uniform(0.75, 2.5)
        if abs(math.sin(a) - 1) < 0.25:
            continue
        r = radius(z) - 0.07
        tower.box((0.1, tower.rng.uniform(0.16, 0.26), 0.12), (math.cos(a) * r, math.sin(a) * r, z),
                  pal.STONE_DEEP, 0.04, 0.12, rot(math.degrees(a), "Z"))
    # 屋根の下の木の輪と持ち送り
    tower.ring(0.76, 0.06, (0, 0, 2.7), pal.WOOD_DARK, 28, 6)
    for k in range(10):
        a = math.tau * k / 10
        tower.box((0.2, 0.07, 0.09), (math.cos(a) * 0.82, math.sin(a) * 0.82, 2.62), pal.WOOD, 0.02,
                  0.05, rot(math.degrees(a), "Z"))
    # とんがり屋根: 輪ごとに瓦を並べる
    tower.turn([(0, 2.7), (0.86, 2.7), (0.42, 3.24), (0, 3.62)], pal.WOOD_DARK, 24)
    rows = 6
    for r in range(rows):
        t0, t1 = r / rows, (r + 1.35) / rows
        r0, r1 = 0.96 * (1 - t0) + 0.02, max(0.96 * (1 - t1), 0.02)
        z0, z1 = 2.7 + 0.98 * t0, 2.7 + 0.98 * min(t1, 1.0)
        count = max(7, round(math.tau * r0 / 0.27))
        slope = math.atan2(z1 - z0, r0 - r1)
        for c in range(count):
            a = math.tau * (c + 0.5 * (r % 2)) / count
            half = math.pi * r0 / count - 0.004
            long = math.hypot(z1 - z0, r0 - r1)
            top = max(half * r1 / r0, 0.015)
            outline = [(top, long), (-top, long)]
            outline += [(-half * math.cos(t), half * 0.6 * (1 - math.sin(t))) for t in (math.pi * k / 4 for k in range(5))]
            m = (Matrix.Translation((math.cos(a) * r0, math.sin(a) * r0, z0)) @ rot(math.degrees(a) + 90, "Z")
                 @ rot(math.degrees(slope), "X"))
            tower.paint(tower._tile(outline, 0.045, m), tower.rng.choice(("#7d93b8", "#6e84ab", "#93a7c8")), 0.07)
    tower.ball(0.1, (0, 0, 3.7), pal.HONEY, (1, 1, 1.2))
    _door(tower, 0.0, 0.88, 0.5, 0.95, pal.SKY_DEEP, 0.08)
    _window(tower, 0.0, 1.62, 0.17, Matrix.Translation((0, 0.8, 0)))
    for s in (-1, 1):
        _window(tower, 0.0, 1.3, 0.16, Matrix.Translation((s * 0.82, 0, 0)) @ rot(-90 * s, "Z"))
    tower.rod(0.08, (0, 0.5, 2.4), (0, 1.02, 2.4), pal.WOOD_DARK, 10)
    _ivy(tower, [(-0.6, 0.72, 0.1), (-0.56, 0.72, 0.6), (-0.42, 0.75, 1.1), (-0.5, 0.64, 1.6)], 44, 0.12)
    for k in range(7):
        a = 0.6 + k * 0.95
        if abs(a - math.pi / 2) < 0.5:
            continue
        x, y = math.cos(a) * 1.05, math.sin(a) * 1.05
        for _ in range(7):
            tower.leaf((x + tower.rng.uniform(-0.12, 0.12), y + tower.rng.uniform(-0.1, 0.1), 0.09),
                       (math.cos(a), math.sin(a), 0.8), 0.17, tower.rng.choice((pal.LEAF, pal.LEAF_DEEP)))
        tower.flower((x, y, 0.2), 0.07, tower.rng.choice(FLOWERS))

    sails = craft.Kit(22)
    sails.turn(pal.rounded_profile(0.13, 0.14, 0.04, 3, -0.07), pal.WOOD_DARK, 14, matrix=rot(-90, "X"))
    sails.ball(0.06, (0, 0.09, 0), pal.HONEY)
    for k in range(4):
        blade = sails.box((0.07, 0.06, 1.62), (0, 0, 0.84), pal.WOOD, 0.015)
        blade += sails.box((0.4, 0.018, 1.12), (0.23, 0.0, 1.03), "#fdf3e0", 0.008, 0.02)
        blade += sails.box((0.38, 0.024, 0.2), (0.23, 0.0, 1.18), pal.SKY, 0.008, 0.02)
        for z in (0.48, 0.76, 1.04, 1.32, 1.58):
            blade += sails.box((0.44, 0.045, 0.035), (0.22, 0.0, z), pal.WOOD, 0.01)
        blade += sails.box((0.04, 0.045, 1.14), (0.43, 0.0, 1.03), pal.WOOD, 0.012)
        sails.move(blade, rot(k * 90 + 20, "Y"))
    tower_obj = tower.object("Windmill", mats)
    sails_obj = sails.object("Sails", mats[:1], ground=False, strength=0.5)
    sails_obj.location = (0, 1.1, 2.4)
    spin(sails_obj, "spin", 144, 1, 1.0)
    root = _root("OwWindmillRoot", [tower_obj, sails_obj])
    rigmod.save_and_export_rigged("ow_windmill", [root, tower_obj, sails_obj])


def build_fountain():
    """噴水: 石を組んだ水盤、彫りのある柱と 2 段の皿、流れ落ちる水、睡蓮と苔。"""

    def build(kit):
        kit.turn([(0, 0), (1.28, 0), (1.3, 0.04), (1.26, 0.09), (0, 0.09)], pal.STONE_DEEP, 36)
        kit.soft(kit.turn([(0, 0.08), (1.02, 0.08), (1.02, 0.42), (0.96, 0.42), (0.96, 0.16), (0, 0.16)], pal.STONE, 36))
        for row, (z, h, count) in enumerate(((0.18, 0.17, 18), (0.35, 0.16, 18))):
            kit.stones_ring(1.09, z, (0.2, h), count, pal.STONE, at=(0, 0, 0))
        kit.stones_ring(1.09, 0.48, (0.3, 0.1), 16, "#f3e9d6", jitter=0.05)
        kit.special(pal.lathe(kit.bm, [(0, 0.38), (0.98, 0.38)], 36), craft.WATER)
        # 水面の輪
        for r in (0.42, 0.6):
            kit.special(pal.torus(kit.bm, r, 0.012, (0, 0, 0.385), 32, 4), craft.WATER)
        column = [(0, 0.15), (0.3, 0.15), (0.31, 0.4), (0.24, 0.46), (0.14, 0.52), (0.12, 0.7), (0.16, 0.8),
                  (0.12, 0.88), (0.12, 0.96), (0.2, 1.0), (0, 1.0)]
        kit.turn(column, pal.STONE, 20)
        kit.ring(0.155, 0.03, (0, 0, 0.8), pal.STONE_DEEP, 20)
        bowl = [(0, 0.96), (0.2, 0.98), (0.46, 1.1), (0.55, 1.2), (0.53, 1.24), (0.47, 1.2), (0, 1.14)]
        kit.turn(bowl, "#f3e9d6", 32)
        for k in range(12):
            a = math.tau * k / 12
            kit.ball(0.05, (math.cos(a) * 0.4, math.sin(a) * 0.4, 1.075), pal.STONE_DEEP, (1, 1, 0.8))
        kit.special(pal.lathe(kit.bm, [(0, 1.2), (0.49, 1.2)], 28), craft.WATER)
        kit.turn([(0, 1.12), (0.08, 1.12), (0.06, 1.32), (0.13, 1.4), (0, 1.42)], pal.STONE, 14)
        # 水: 上に小さく吹き上がり、皿のふちから 8 筋落ちる
        kit.special(pal.ellipsoid(kit.bm, 0.085, (0, 0, 1.5), (1, 1, 1.35), (12, 8)), craft.WATER)
        for k in range(8):
            a = math.tau * (k + 0.5) / 8
            c, n = math.cos(a), math.sin(a)
            pts = [(c * r, n * r, z) for r, z in ((0.5, 1.21), (0.57, 1.23), (0.63, 1.14), (0.67, 0.9), (0.69, 0.62), (0.7, 0.38))]
            kit.special(kit.tube(pts, [0.03, 0.035, 0.032, 0.026, 0.024, 0.034], pal.SKY, 6), craft.WATER)
            kit.special(pal.torus(kit.bm, 0.06, 0.012, (c * 0.7, n * 0.7, 0.39), 12, 4), craft.WATER)
        # 睡蓮
        for a, r, s in ((0.5, 0.82, 0.12), (0.85, 0.86, 0.08), (2.7, 0.83, 0.12), (4.3, 0.84, 0.11), (4.65, 0.85, 0.08)):
            at = (math.cos(a) * r, math.sin(a) * r, 0.392)
            pts = [(math.cos(t) * s, math.sin(t) * s) for t in (0.35 + (math.tau - 0.7) * i / 11 for i in range(12))] + [(0, 0)]
            kit.plate(pts, 0.012, pal.LEAF_DEEP, at, rot(math.degrees(a) * 2, "Z"), 0)
            if s > 0.1:
                kit.flower((at[0], at[1], 0.43), 0.07, "#f7c6cf")
        # 足もとの草花（当たり判定の円の中）
        for k in range(9):
            a = math.tau * k / 9 + 0.2
            x, y = math.cos(a) * 1.27, math.sin(a) * 1.27
            for _ in range(8):
                kit.leaf((x + kit.rng.uniform(-0.12, 0.12), y + kit.rng.uniform(-0.12, 0.12), kit.rng.uniform(0.04, 0.13)),
                         (math.cos(a) + kit.rng.uniform(-0.5, 0.5), math.sin(a) + kit.rng.uniform(-0.5, 0.5), 0.8),
                         0.17, kit.rng.choice((pal.LEAF, pal.LEAF_DEEP, pal.LEAF_LIGHT)))
            if k % 2 == 0:
                kit.flower((x, y, 0.19), 0.07, kit.rng.choice(FLOWERS))

    craft.export_static("ow_fountain", "OwFountain", build, 31)


def _bucket(kit, at, r, h, color=pal.WOOD_LIGHT):
    kit.turn([(0, 0), (r * 0.82, 0), (r, h), (r * 0.86, h), (r * 0.74, h * 0.6), (0, h * 0.6)], color, 14, at)
    for z in (0.22, 0.78):
        kit.ring(r * (0.83 + 0.17 * z) + 0.004, 0.009, (at[0], at[1], at[2] + h * z), pal.BRASS_DEEP, 14, 4)


def build_garden():
    """畑: 板で囲った土、キャベツ・にんじん・トマトの列、じょうろ、柵と板の看板。"""

    def build(kit):
        for y in (-0.72, 0.72):
            for z, c in ((0.08, pal.WOOD), (0.22, pal.WOOD_LIGHT)):
                kit.box((2.34, 0.08, 0.13), (0, y, z), c, 0.025, 0.07)
        for x in (-1.13, 1.13):
            for z, c in ((0.08, pal.WOOD_LIGHT), (0.22, pal.WOOD)):
                kit.box((0.08, 1.42, 0.13), (x, 0, z), c, 0.025, 0.07)
            for y in (-0.72, 0.72):
                kit.rod(0.06, (x, y, 0.0), (x, y, 0.36), pal.WOOD_DARK, 8)
        kit.soft(kit.box((2.2, 1.38, 0.18), (0, 0, 0.12), "#8f6242", 0.03))
        for k in range(5):  # うね
            x = -0.88 + 0.44 * k
            kit.ball(0.16, (x, 0, 0.2), "#a27350", (1, 4.0, 0.5), 0.06, (12, 8))
        for j in range(4):
            y = -0.48 + 0.32 * j
            for x in (-0.88, 0.0):  # キャベツ
                kit.ball(0.095, (x, y, 0.33), pal.LEAF_LIGHT, (1, 1, 0.9), 0.05, (10, 7))
                for i in range(7):
                    a = math.tau * i / 7
                    kit.leaf((x + math.cos(a) * 0.1, y + math.sin(a) * 0.1, 0.32), (math.cos(a), math.sin(a), 0.45), 0.17,
                             kit.rng.choice((pal.LEAF, pal.LEAF_LIGHT)))
            for x in (-0.44, 0.88):  # にんじん（頭だけ出ている）
                kit.ball(0.05, (x, y, 0.29), "#eba45e", (1, 1, 1.1), 0.04, (8, 6))
                for i in range(6):
                    a = math.tau * i / 6
                    kit.leaf((x + math.cos(a) * 0.05, y + math.sin(a) * 0.05, 0.41), (math.cos(a), math.sin(a), 0.2), 0.15, pal.LEAF)
        for y in (-0.42, 0.0, 0.42):  # トマト
            kit.rod(0.016, (0.44, y, 0.2), (0.44, y, 0.74), pal.WOOD_LIGHT, 6)
            for _ in range(16):
                kit.leaf((0.44 + kit.rng.uniform(-0.1, 0.1), y + kit.rng.uniform(-0.1, 0.1), kit.rng.uniform(0.32, 0.7)),
                         (kit.rng.uniform(-1, 1), kit.rng.uniform(-1, 1), 0.5), 0.14, kit.rng.choice((pal.LEAF, pal.LEAF_DEEP)))
            for dx, dy, z in ((0.09, 0.05, 0.45), (-0.08, 0.07, 0.56), (0.03, -0.1, 0.39)):
                kit.ball(0.048, (0.44 + dx, y + dy, z), "#dd8271", (1, 1, 0.92), 0.04, (8, 6))
        # 看板（にんじんの絵）と、じょうろ
        kit.rod(0.028, (-0.95, 0.8, 0), (-0.95, 0.8, 0.6), pal.WOOD_DARK, 8)
        kit.box((0.42, 0.05, 0.28), (-0.95, 0.83, 0.55), pal.WOOD_LIGHT, 0.03)
        kit.ball(0.045, (-0.95, 0.862, 0.52), "#eba45e", (1, 0.35, 1.7))
        for a in (-0.5, 0, 0.5):
            kit.ball(0.028, (-0.95 + a * 0.06, 0.862, 0.625), pal.LEAF_DEEP, (0.6, 0.4, 1.4))
        at = Vector((0.78, 0.78, 0.29))
        kit.turn([(0, 0), (0.1, 0), (0.115, 0.03), (0.105, 0.19), (0.085, 0.19), (0.08, 0.12), (0, 0.12)], pal.SKY_DEEP, 16, at)
        kit.tube([at + Vector(p) for p in ((0.09, 0, 0.05), (0.18, 0, 0.12), (0.25, 0, 0.24))], [0.026, 0.02, 0.018], pal.SKY_DEEP, 8)
        kit.ball(0.04, at + Vector((0.265, 0, 0.255)), pal.SKY, (0.6, 1, 1))
        kit.tube([at + Vector((-0.09 + 0.09 * math.sin(t) * -1, 0, 0.1 + 0.09 * math.cos(t))) for t in (math.pi * i / 6 for i in range(7))], 0.013, pal.SKY_DEEP, 6)

    craft.export_static("ow_garden", "OwGarden", build, 41, strength=0.6)


def build_lookout():
    """見晴らし台: 石の足、筋交いの柱、板の床と手すり、はしご、瓦の六角屋根、旗と望遠鏡。"""

    def build(kit):
        for x in (-0.68, 0.68):
            for y in (-0.68, 0.68):
                kit.stones_ring(0.13, 0.07, (0.15, 0.15), 5, pal.STONE, at=(x, y, 0))
                kit.rod(0.075, (x, y, 0.05), (x * 0.9, y * 0.9, 2.95), pal.WOOD, 10)
        for s in (-1, 1):
            for t in (-1, 1):  # 筋交い
                kit.rod(0.04, (t * 0.66, s * 0.66, 0.35), (-t * 0.62, s * 0.62, 1.85), pal.WOOD_DARK, 7)
                kit.rod(0.04, (s * 0.66, t * 0.66, 0.35), (s * 0.62, -t * 0.62, 1.85), pal.WOOD_DARK, 7) if s < 0 else None
            kit.box((1.5, 0.1, 0.12), (0, s * 0.62, 1.92), pal.WOOD_DARK, 0.025)
        for k in range(8):
            kit.box((0.205, 1.72, 0.07), (-0.735 + 0.21 * k, 0, 2.02), pal.WOOD_LIGHT, 0.02, 0.09)
        for s in (-1, 1):
            for z in (2.28, 2.5):
                kit.box((1.44, 0.05, 0.07), (0, s * 0.64, z), pal.WOOD, 0.02) if s < 0 else None
                kit.box((0.05, 1.3, 0.07), (s * 0.64, 0, z), pal.WOOD, 0.02)
            kit.box((0.42, 0.05, 0.07), (s * 0.45, 0.64, 2.5), pal.WOOD, 0.02)
        # はしご（正面）
        for x in (-0.2, 0.2):
            kit.rod(0.035, (x, 0.98, 0), (x, 0.84, 2.35), pal.WOOD_DARK, 7)
        for k in range(8):
            z = 0.2 + 0.25 * k
            kit.rod(0.026, (-0.2, 0.97 - 0.06 * z, z), (0.2, 0.97 - 0.06 * z, z), pal.WOOD_LIGHT, 6)
        # 四角いとんがり屋根
        kit.box((1.6, 1.6, 0.07), (0, 0, 2.95), pal.WOOD_DARK, 0.02)
        for k in range(4):
            rows, base_half, height = 5, 0.98, 0.72
            for r in range(rows):
                t0, t1 = r / rows, min((r + 1.35) / rows, 1)
                h0, h1 = base_half * (1 - t0), base_half * (1 - t1)
                count = max(1, round(2 * h0 / 0.27))
                slope = math.degrees(math.atan2(height, base_half))
                long = math.hypot(h0 - h1, height * (t1 - t0))
                for c in range(count):
                    lo0, lo1 = -h0 + 2 * h0 * c / count, -h0 + 2 * h0 * (c + 1) / count
                    mid, half = (lo0 + lo1) / 2, (lo1 - lo0) / 2 - 0.004
                    k1 = h1 / h0 if h0 else 0
                    outline = [(lo1 * k1 - mid, long), (lo0 * k1 - mid, long)]
                    outline += [(-half * math.cos(t), half * 0.5 * (1 - math.sin(t))) for t in (math.pi * i / 4 for i in range(5))]
                    m = (rot(90 * k, "Z") @ Matrix.Translation((mid, -h0, 2.96 + height * t0)) @ rot(slope, "X"))
                    kit.paint(kit._tile(outline, 0.045, m), kit.rng.choice(("#7f9f6a", "#6f9160", "#93b07a")), 0.07)
        kit.rod(0.026, (0, 0, 3.6), (0, 0, 4.0), pal.WOOD_LIGHT, 7)
        kit.ball(0.05, (0, 0, 3.7), pal.HONEY)
        flag = [(0, 0), (0.42, 0.02), (0.33, 0.12), (0.42, 0.23), (0, 0.24)]
        kit.plate(flag, 0.02, pal.SKY, (0.02, 0.01, 3.74), rot(90, "X"), 0.004)
        # 望遠鏡
        kit.rod(0.02, (0.3, 0.45, 2.05), (0.3, 0.45, 2.55), pal.WOOD_DARK, 6)
        kit.rod(0.05, (0.3, 0.28, 2.54), (0.3, 0.66, 2.64), pal.BRASS, 10)
        kit.ring(0.055, 0.014, (0.3, 0.64, 2.635), pal.BRASS_DEEP, 12, 5, rot(75, "X"))

    craft.export_static("ow_lookout", "OwLookout", build, 51)


def build_stall():
    """屋台: 板のカウンター、垂れのある縞の日よけ、かごの果物、びん、吊り灯り、葉の飾りひも。"""

    def build(kit):
        for k in range(9):
            kit.box((0.19, 0.06, 0.74), (-0.76 + 0.19 * k, 0.46, 0.44), pal.WOOD_LIGHT if k % 2 else pal.WOOD, 0.018, 0.08)
        for x in (-0.84, 0.84):
            for k in range(4):
                kit.box((0.06, 0.18, 0.74), (x, -0.2 + 0.19 * k, 0.44), pal.WOOD, 0.018, 0.08)
        kit.box((1.78, 0.1, 0.09), (0, 0.45, 0.06), pal.WOOD_DARK, 0.02)
        kit.box((1.6, 0.7, 0.06), (0, 0.08, 0.2), pal.WOOD_DARK, 0.02)
        for k in range(4):
            kit.box((1.94, 0.225, 0.07), (0, -0.24 + 0.232 * k, 0.86), pal.WOOD_LIGHT, 0.022, 0.07)
        for x in (-0.86, 0.86):
            kit.rod(0.045, (x, 0.5, 0.0), (x, 0.5, 1.82), pal.WOOD_DARK, 10)
            kit.rod(0.045, (x, -0.32, 0.0), (x, -0.32, 2.02), pal.WOOD_DARK, 10)
        kit.rod(0.035, (-0.9, 0.5, 1.8), (0.9, 0.5, 1.8), pal.WOOD_DARK, 8)
        kit.rod(0.035, (-0.9, -0.32, 2.0), (0.9, -0.32, 2.0), pal.WOOD_DARK, 8)
        # 日よけ: たわんだ布を縞ごとに。前は丸い垂れ
        n, w = 8, 1.92 / 8
        profile = [(-0.42, 2.06), (-0.1, 1.99), (0.25, 1.9), (0.55, 1.84), (0.72, 1.8), (0.755, 1.76)]
        for k in range(n):
            color = pal.LEAF if k % 2 else "#fff6e4"
            x0, x1 = -0.96 + w * k, -0.96 + w * (k + 1)
            rings = []
            for y, z in profile:
                rings.append([(x0, y, z), (x1, y, z), (x1, y, z + 0.035), ((x0 + x1) / 2, y, z + 0.05), (x0, y, z + 0.035)])
            kit.soft(kit.loft(rings, color, 0.02))
            outline = [(w / 2 - 0.004, 0), (-w / 2 + 0.004, 0)]
            outline += [(-math.cos(t) * (w / 2 - 0.004), -0.07 - math.sin(t) * 0.09) for t in (math.pi * i / 6 for i in range(7))]
            kit.soft(kit.plate(outline, 0.03, color, ((x0 + x1) / 2, 0.775, 1.795), rot(90, "X"), 0.006, 0.02))
        # 品物
        baskets = ((-0.6, "#dd8271"), (-0.12, "#eec268"), (0.36, "#a8c878"))
        for x, color in baskets:
            _bucket(kit, (x, 0.22, 0.9), 0.2, 0.13)
            for k in range(8):
                a = math.tau * k / 6
                r = 0.105 if k < 6 else 0.035
                at = (x + math.cos(a) * r, 0.22 + math.sin(a) * r, 1.035 if k < 6 else 1.12)
                kit.ball(0.066, at, color, (1, 1, 0.94), 0.07, (10, 7))
                if k % 2 == 0:
                    kit.leaf((at[0], at[1], at[2] + 0.07), (0.3, 0.5, 1), 0.07, pal.LEAF_DEEP)
        for k, color in enumerate(("#eec268", "#e7b6c4", "#a9c9e4")):  # びん
            at = (0.72, -0.12 + 0.19 * k, 0.895)
            kit.turn([(0, 0), (0.065, 0), (0.07, 0.02), (0.07, 0.13), (0.045, 0.16), (0.045, 0.18), (0, 0.18)], color, 12, at)
            kit.turn([(0, 0.175), (0.055, 0.175), (0.055, 0.205), (0, 0.21)], pal.CREAM, 12, at)
        # 吊り灯りと、葉の飾りひも
        for x in (-0.55, 0.55):
            kit.rod(0.008, (x, 0.5, 1.66), (x, 0.5, 1.8), pal.WOOD_DARK, 5)
            kit.special(pal.ellipsoid(kit.bm, 0.075, (x, 0.5, 1.58), (1, 1, 1.1), (12, 8)), craft.GLOW)
            kit.ring(0.045, 0.014, (x, 0.5, 1.655), pal.BRASS_DEEP, 12, 5)
        rope = [(-0.84 + 1.68 * i / 12, 0.55, 0.78 - 0.12 * math.sin(math.pi * ((i * 2 / 12) % 1))) for i in range(13)]
        kit.tube(rope, 0.01, pal.WOOD_DARK, 5)
        for i, p in enumerate(rope):
            for s in (-1, 1):
                kit.leaf((p[0] + s * 0.03, p[1] + 0.015, p[2] - 0.02), (s * 0.5, 1, 0), 0.1, kit.rng.choice((pal.LEAF, pal.LEAF_LIGHT)))
            if i % 3 == 0:
                kit.flower((p[0], 0.575, p[2]), 0.05, FLOWERS[(i // 3) % 4], matrix=rot(-90, "X"))
        # 横の木箱
        for z in (0.09, 0.21):
            kit.box((0.5, 0.04, 0.1), (-0.55, 0.66, z), pal.WOOD, 0.015, 0.08)
        for x in (-0.78, -0.32):
            kit.box((0.04, 0.2, 0.26), (x, 0.58, 0.15), pal.WOOD_DARK, 0.012)
        for k in range(5):
            kit.ball(0.07, (-0.72 + 0.085 * k, 0.58, 0.27), pal.LEAF_LIGHT if k % 2 else "#eba45e", (1, 1, 1), 0.06, (9, 7))

    craft.export_static("ow_stall", "OwStall", build, 61)


PAVING = ("#ddd0b8", "#d2c3a8", "#e6dac4", "#c9bca6")


def _flagstone(kit, points, height, color):
    """上が少し丸い敷石 1 枚（見えない裏と深い側面は作らない）。"""
    cx = sum(p[0] for p in points) / len(points)
    cy = sum(p[1] for p in points) / len(points)
    rings = []
    for k, z in ((1.0, 0.0), (0.97, height * 0.7), (0.86, height)):
        rings.append([(cx + (x - cx) * k, cy + (y - cy) * k, z) for x, y in points])
    faces = kit.loft(rings, color, 0.06, caps=False)
    top = kit.bm.faces.new([v for v in _ring_verts(kit, faces, height)])
    top.normal_update()
    if top.normal.z < 0:
        top.normal_flip()
    kit.paint([top], color, 0.0)
    for loop in top.loops:  # 面取りの面と同じ色にする
        for other in loop.vert.link_loops:
            if other.face is not top:
                loop[kit.layer] = other[kit.layer]
                break


def _ring_verts(kit, faces, z):
    seen = []
    for f in faces:
        for v in f.verts:
            if abs(v.co.z - z) < 1e-6 and v not in seen:
                seen.append(v)
    cx = sum(v.co.x for v in seen) / len(seen)
    cy = sum(v.co.y for v in seen) / len(seen)
    return sorted(seen, key=lambda v: math.atan2(v.co.y - cy, v.co.x - cx))


def build_paving():
    """町の石畳: 噴水のまわりの丸い敷石（town_plaza）と、道の飛び石のひと組（town_path。長さ 1.5 m）。"""

    def plaza(kit):
        r = 1.42
        widths = (0.42, 0.46, 0.24, 0.5, 0.5, 0.46)
        for row, width in enumerate(widths):
            mid = r + width / 2
            count = round(math.tau * mid / (0.36 if row == 2 else 0.62))
            shift = kit.rng.random()
            for k in range(count):
                if row == len(widths) - 1 and kit.rng.random() < 0.38:
                    continue  # いちばん外は、ところどころ芝に消える
                a0, a1 = math.tau * (k + shift) / count, math.tau * (k + 1 + shift) / count
                gap = 0.022
                pts = []
                for radius, angles in ((r + gap, (a0, (a0 + a1) / 2, a1)), (r + width - gap, (a1, (a0 + a1) / 2, a0))):
                    for i, a in enumerate(angles):
                        trim = gap / radius * (1 if (a == a0) else (-1 if a == a1 else 0))
                        j = kit.rng.uniform(-0.018, 0.018)
                        pts.append((math.cos(a + trim) * (radius + j), math.sin(a + trim) * (radius + j)))
                color = "#a9bccb" if row == 2 else kit.rng.choice(PAVING)
                _flagstone(kit, pts, 0.055 + kit.rng.uniform(0, 0.012), color)
            r += width

    def path(kit):
        spots = ((-0.42, -0.42, 0.33), (0.3, -0.5, 0.36), (-0.12, 0.08, 0.3), (0.52, 0.12, 0.27), (-0.56, 0.32, 0.27),
                 (0.16, 0.56, 0.31), (-0.3, 0.68, 0.15), (0.62, 0.55, 0.13), (-0.78, -0.08, 0.13))
        for x, y, r in spots:
            turn = kit.rng.uniform(0, math.tau)
            n = 7
            pts = []
            for k in range(n):
                a = turn + math.tau * k / n
                q = r * kit.rng.uniform(0.86, 1.06)
                pts.append((x + math.cos(a) * q * 1.08, y + math.sin(a) * q * 0.9))
            _flagstone(kit, pts, 0.05 + kit.rng.uniform(0, 0.012), kit.rng.choice(PAVING))

    craft.export_static("town_plaza", "TownPlaza", plaza, 91, ground=False, strength=0.4, distance=0.1)
    craft.export_static("town_path", "TownPath", path, 92, ground=False, strength=0.4, distance=0.1)


BUILDERS = {
    "house": build_house,
    "house_moss": build_house_moss,
    "house_slate": build_house_slate,
    "windmill": build_windmill,
    "fountain": build_fountain,
    "garden": build_garden,
    "lookout": build_lookout,
    "stall": build_stall,
    "paving": build_paving,
}


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    for name in argv or list(BUILDERS):
        BUILDERS[name]()


if __name__ == "__main__":
    main()
