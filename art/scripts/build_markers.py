"""目印と拾える物（ゴールの旗・チェックポイントの台・入口の門・器のメダル・装備・生き物の巣）を作る。

    blender -b --factory-startup --python art/scripts/build_markers.py              # 全部
    blender -b --factory-startup --python art/scripts/build_markers.py -- goal      # 一部（BUILDERS）

方針（docs/art-direction.md）:
- 役割を色と形の両方で示す。ゴール＝夕日色の旗と「集まる」印（真ん中の丸を4つの丸が囲む）、
  チェックポイント＝若葉色の灯り、入口＝空色の門、能力＝はちみつ色のメダル、禁止＝灰の地に赤い輪と斜線。
- 当たり判定はゲーム側（無いか、箱）で、モデルは見た目だけ。原点は足もと（器は中心）。
- ゴールの旗の布は "Flag" という子オブジェクトで、原点が竿の位置（ゲームで揺らす）。
- 器のメダルは正面が ±Y（Godot の ±Z）。記号はゲームが面の上に絵（assets/icons/glyph_*.png）を重ねる。
"""

import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_assets as base  # noqa: E402
import craft  # noqa: E402
import palette as pal  # noqa: E402
from palette import rot  # noqa: E402


def mat(name, color, roughness=0.8, emission=None, strength=0.0, metallic=0.0):
    return base.material(name, color, roughness, metallic, emission=emission, strength=strength)


def part(name, mats, build, smooth=55):
    bm = bmesh.new()
    build(bm)
    return base.mesh_object(name, bm, mats, smooth_angle=smooth)


def group(name, children):
    root = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(root)
    for obj in children:
        obj.parent = root
        obj.matrix_parent_inverse = root.matrix_world.inverted()
    return root


def export(file_name, root_name, objects):
    root = group(root_name, objects)
    base.save_and_export(file_name, [root] + objects)


def _verts(faces):
    return list({v for f in faces for v in f.verts})


# --- ゴール ------------------------------------------------------------------------


def _flag_wave(x):
    """旗の布のゆるい波（竿から離れるほど大きい）。"""
    return math.sin(x * 5.5) * 0.05 * min(1.0, x / 0.35)


def build_goal_flag():
    """「全員でここに集まる」旗: 丸い石の台、木の竿、夕日色の布に「集まる」印。"""
    base.reset_scene()
    stone = mat("Stone", pal.STONE, 0.85)
    stone_deep = mat("StoneDeep", pal.STONE_DEEP, 0.9)
    wood = mat("Wood", pal.WOOD_LIGHT, 0.75)
    honey = mat("Honey", pal.HONEY, 0.4, emission=pal.SUN_SOFT, strength=0.6)
    cloth = mat("Cloth", pal.SUN, 0.85)
    cloth_deep = mat("ClothDeep", "#d9793a", 0.85)
    mark = mat("Mark", pal.CREAM, 0.8)

    def stand(bm):
        pal.lathe(bm, pal.rounded_profile(0.42, 0.12, 0.05), 32, 1)
        pal.lathe(bm, pal.rounded_profile(0.3, 0.12, 0.05, bottom=0.1), 32, 0)
        pal.capsule(bm, 0.045, (0, 0, 0.15), (0, 0, 2.45), 14, 2)
        pal.ellipsoid(bm, 0.085, (0, 0, 2.5), (1, 1, 1), (18, 12), 3)
        pal.torus(bm, 0.055, 0.02, (0, 0, 2.38), 16, 6, 2)

    pole = part("FlagPole", [stone, stone_deep, wood, honey], stand)

    width, height, top = 0.95, 0.62, 2.36
    cols, rows = 24, 8

    def flag(bm):
        # 布: 格子を波打たせ、裏表に厚みを付ける。端は燕尾（V字の切り欠き）
        def notch(z):
            return width - 0.16 * (1.0 - abs((z - (top - height / 2)) / (height / 2)))

        grid = []
        for i in range(cols + 1):
            column = []
            for k in range(rows + 1):
                z = top - height + height * k / rows
                x = 0.05 + (notch(z) - 0.05) * i / cols
                column.append((x, z))
            grid.append(column)
        sheets = []
        for y_off in (0.014, -0.014):
            sheet = [[bm.verts.new((x, _flag_wave(x) + y_off, z)) for x, z in col] for col in grid]
            sheets.append(sheet)
        faces = []
        front, back = sheets
        for i in range(cols):
            for k in range(rows):
                faces.append(bm.faces.new((front[i][k], front[i + 1][k], front[i + 1][k + 1],
                                           front[i][k + 1])))
                faces.append(bm.faces.new((back[i][k], back[i][k + 1], back[i + 1][k + 1],
                                           back[i + 1][k])))
        # 縁を閉じる
        for i in range(cols):
            for k in (0, rows):
                faces.append(bm.faces.new((front[i][k], back[i][k], back[i + 1][k], front[i + 1][k])))
        for i in (0, cols):
            for k in range(rows):
                faces.append(bm.faces.new((front[i][k], front[i][k + 1], back[i][k + 1], back[i][k])))
        bmesh.ops.recalc_face_normals(bm, faces=faces)
        for f in faces:
            f.material_index = 0
        # 竿に巻く筒
        pal.capsule(bm, 0.06, (0.0, 0.0, top - height - 0.02), (0.0, 0.0, top + 0.02), 14, 1)
        # 「集まる」印: 真ん中の丸を、4つの小さな丸が囲む（両面）
        cx, cz = 0.44, top - height / 2
        spots = [(cx, cz, 0.085)]
        for k in range(4):
            a = math.tau * k / 4 + math.pi / 4
            spots.append((cx + math.cos(a) * 0.17, cz + math.sin(a) * 0.17, 0.045))
        for x, z, r in spots:
            for side in (1, -1):
                y = _flag_wave(x) + side * 0.018
                pal.ellipsoid(bm, r, (x, y, z), (1.0, 0.18, 1.0), (16, 8), 2)

    cloth_obj = part("Flag", [cloth, cloth_deep, mark], flag)
    base._join_as("Flag", [cloth_obj], (0, 0, 0))
    export("goal_flag", "GoalFlag", [pole, cloth_obj])


def build_goal_corner():
    """ゴールの範囲の四隅に立てる、小さな灯りの杭。"""
    base.reset_scene()
    stone = mat("Stone", pal.STONE, 0.85)
    wood = mat("Wood", pal.WOOD, 0.75)
    glow = mat("Glow", pal.SUN_SOFT, 0.4, emission=pal.SUN_SOFT, strength=1.4)

    def build(bm):
        pal.lathe(bm, pal.rounded_profile(0.16, 0.1, 0.04), 20, 0)
        pal.capsule(bm, 0.05, (0, 0, 0.05), (0, 0, 0.5), 12, 1)
        pal.ellipsoid(bm, 0.09, (0, 0, 0.58), (1, 1, 1.1), (16, 10), 2)
        pal.torus(bm, 0.06, 0.02, (0, 0, 0.5), 14, 6, 1)

    export("goal_corner", "GoalCorner", [part("GoalCorner", [stone, wood, glow], build)])


# --- チェックポイント・入口 -------------------------------------------------------


def _pad(bm, ring_index, stone=0, stone_deep=1):
    """丸い石の台（縁が丸い）と、光る輪。"""
    pal.lathe(bm, pal.rounded_profile(0.95, 0.07, 0.035), 40, stone_deep)
    pal.lathe(bm, pal.rounded_profile(0.86, 0.11, 0.045), 40, stone)
    flat = Vector((1.0, 1.0, 0.35))
    faces = pal.torus(bm, 0.62, 0.05, (0, 0, 0), 48, 8, ring_index)
    bmesh.ops.scale(bm, vec=flat, verts=_verts(faces))
    bmesh.ops.translate(bm, vec=Vector((0, 0, 0.11)), verts=_verts(faces))


def build_checkpoint_pad():
    """チェックポイント: 丸い台に若葉の光る輪、中央に四つ葉、奥に小さな灯り。"""
    base.reset_scene()
    stone = mat("PadStone", pal.STONE, 0.85)
    stone_deep = mat("PadStoneDeep", pal.STONE_DEEP, 0.9)
    glow = mat("PadGlow", pal.LEAF_LIGHT, 0.4, emission=pal.LEAF_LIGHT, strength=1.1)
    leaf = mat("PadLeaf", pal.LEAF, 0.7)
    wood = mat("Wood", pal.WOOD, 0.75)
    wood_dark = mat("WoodDark", pal.WOOD_DARK, 0.75)

    def build(bm):
        _pad(bm, 2)
        for k in range(4):
            a = math.tau * k / 4 + math.pi / 4
            faces = pal.ellipsoid(bm, 0.16, (0, 0, 0), (1.0, 0.62, 0.12), (16, 8), 3)
            verts = _verts(faces)
            bmesh.ops.translate(bm, vec=Vector((0.15, 0, 0)), verts=verts)
            bmesh.ops.rotate(bm, verts=verts, cent=(0, 0, 0), matrix=rot(math.degrees(a), "Z"))
            bmesh.ops.translate(bm, vec=Vector((0, 0, 0.115)), verts=verts)
        # 奥（+Y。Godot では -Z ＝北。出現地点は南にあることが多い）の灯り
        post = Vector((0.0, 0.74, 0.0))
        pal.capsule(bm, 0.045, post + Vector((0, 0, 0.08)), post + Vector((0, 0, 0.92)), 12, 4)
        pal.capsule(bm, 0.025, post + Vector((0, 0, 0.9)), post + Vector((0, -0.16, 0.9)), 8, 4)
        lamp = post + Vector((0, -0.17, 0.74))
        pal.rounded_box(bm, (0.16, 0.16, 0.03), lamp + Vector((0, 0, 0.12)), 0.012, 2, 5)
        pal.rounded_box(bm, (0.14, 0.14, 0.03), lamp + Vector((0, 0, -0.1)), 0.012, 2, 5)
        pal.ellipsoid(bm, 0.07, lamp, (1, 1, 1.25), (16, 10), 2)

    obj = part("CheckpointPad", [stone, stone_deep, glow, leaf, wood, wood_dark], build)
    export("checkpoint_pad", "CheckpointPadRoot", [obj])


def build_entrance_gate():
    """ハブの入口（と帰り道）: 丸い台に空色の輪、木の丸い門と、何も書いていない吊り札。
    文字はゲームが札の上に浮かべる（世界観が決まるまで札に刻まない）。"""
    base.reset_scene()
    stone = mat("PadStone", pal.STONE, 0.85)
    stone_deep = mat("PadStoneDeep", pal.STONE_DEEP, 0.9)
    glow = mat("GateGlow", pal.SKY, 0.4, emission=pal.SKY, strength=1.1)
    wood = mat("Wood", pal.WOOD_LIGHT, 0.75)
    wood_dark = mat("WoodDark", pal.WOOD, 0.75)
    accent = mat("GateAccent", pal.SKY_DEEP, 0.7)
    leaf = mat("Leaf", pal.LEAF, 0.75)

    def build(bm):
        _pad(bm, 2)
        span, post_h = 0.98, 1.55
        for sx in (-1, 1):
            pal.lathe(bm, pal.rounded_profile(0.14, 0.16, 0.05), 18, 4, (sx * span, 0, 0.05))
            pal.capsule(bm, 0.075, (sx * span, 0, 0.1), (sx * span, 0, post_h + 0.05), 16, 3)
            pal.torus(bm, 0.078, 0.022, (sx * span, 0, 0.28), 16, 6, 5)
        arch = pal.torus(bm, span, 0.075, (0, 0, 0), 28, 12, 3, arc=math.pi)
        verts = _verts(arch)
        bmesh.ops.rotate(bm, verts=verts, cent=(0, 0, 0), matrix=rot(90, "X"))
        bmesh.ops.scale(bm, vec=Vector((1.0, 1.0, 0.55)), verts=verts)
        bmesh.ops.translate(bm, vec=Vector((0, 0, post_h)), verts=verts)
        pal.ellipsoid(bm, 0.09, (0, 0, post_h + span * 0.55 + 0.04), (1, 1, 1), (16, 10), 5)
        # 吊り札
        board_z = post_h + 0.05
        for sx in (-1, 1):
            pal.capsule(bm, 0.012, (sx * 0.26, 0, board_z + 0.1), (sx * 0.26, 0, post_h + 0.5), 6, 4)
        pal.rounded_box(bm, (0.66, 0.06, 0.26), (0, 0, board_z), 0.03, 3, 3)
        # 門に絡む小さな葉
        for k, t in enumerate((0.18, 0.32, 0.68, 0.82)):
            a = math.pi * t
            at = Vector((math.cos(a) * span, 0.06, post_h + math.sin(a) * span * 0.55))
            faces = pal.ellipsoid(bm, 0.07, (0, 0, 0), (1.0, 0.35, 0.6), (12, 8), 6)
            lv = _verts(faces)
            bmesh.ops.rotate(bm, verts=lv, cent=(0, 0, 0), matrix=rot(40 + k * 50, "Y"))
            bmesh.ops.translate(bm, vec=at, verts=lv)

    obj = part("EntranceGate", [stone, stone_deep, glow, wood, wood_dark, accent, leaf], build)
    export("entrance_gate", "EntranceGateRoot", [obj])


# --- 器（世界に落ちている物） -------------------------------------------------------


def _coin(bm, radius, thickness, rim_index, face_index):
    """±Y を向いた丸いメダル。縁は太く丸く、面は少しくぼむ。"""
    t = thickness / 2
    profile = [(0.0, -t + 0.012), (radius - 0.06, -t + 0.012), (radius - 0.045, -t),
               (radius - 0.012, -t + 0.004), (radius, -t + 0.02), (radius + 0.004, 0.0),
               (radius, t - 0.02), (radius - 0.012, t - 0.004), (radius - 0.045, t),
               (radius - 0.06, t - 0.012), (0.0, t - 0.012)]
    faces = pal.lathe(bm, profile, 48, rim_index, matrix=rot(-90, "X"))
    for f in faces:
        n = f.normal
        if abs(n.y) > 0.97 and Vector(f.calc_center_median()).length < radius - 0.055:
            f.material_index = face_index
    return faces


def build_vessel_medal():
    """能力の器: はちみつ色のメダル。"""
    base.reset_scene()
    rim = mat("Rim", pal.HONEY_DEEP, 0.4, metallic=0.3)
    face = mat("Face", pal.HONEY, 0.5, metallic=0.15)

    def build(bm):
        _coin(bm, 0.27, 0.08, 0, 1)

    export("vessel_medal", "VesselMedal", [part("Medal", [rim, face], build, smooth=40)])


def build_ban_medal():
    """禁止の器: くすんだ灰のメダルに、赤い輪と斜線（両面）。色だけに頼らず形でも禁止と分かる。"""
    base.reset_scene()
    rim = mat("Rim", pal.PEWTER_DEEP, 0.5, metallic=0.2)
    face = mat("Face", pal.PEWTER, 0.6)
    red = mat("BanRed", pal.BAN, 0.5, emission=pal.BAN, strength=0.25)

    def build(bm):
        _coin(bm, 0.27, 0.08, 0, 1)
        for side in (1, -1):
            y = side * 0.036
            faces = pal.torus(bm, 0.175, 0.022, (0, 0, 0), 40, 8, 2, matrix=rot(-90, "X"))
            bmesh.ops.scale(bm, vec=Vector((1, 0.6, 1)), verts=_verts(faces))
            bmesh.ops.translate(bm, vec=Vector((0, y, 0)), verts=_verts(faces))
            bar = pal.capsule(bm, 0.02, (-0.12, 0, -0.12), (0.12, 0, 0.12), 10, 2)
            bmesh.ops.scale(bm, vec=Vector((1, 0.6, 1)), verts=_verts(bar))
            bmesh.ops.translate(bm, vec=Vector((0, y, 0)), verts=_verts(bar))

    export("ban_medal", "BanMedal", [part("Medal", [rim, face, red], build, smooth=40)])


# --- 装備・ダッシュ ----------------------------------------------------------------


def _merge_smooth(kit, balls, resolution, color, smooth_steps=6, faces=2600):
    """球とカプセルの集まりを、つなぎ目のない 1 つの丸い形に溶かす（ボクセルで作り直してならす）。"""
    mesh = bpy.data.meshes.new("Blend")
    bm = bmesh.new()
    for kind, *args in balls:
        (pal.ellipsoid if kind == "ball" else pal.capsule)(bm, *args)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new("Blend", mesh)
    bpy.context.collection.objects.link(obj)
    remesh = obj.modifiers.new("Remesh", "REMESH")
    remesh.mode = "VOXEL"
    remesh.voxel_size = resolution
    soften = obj.modifiers.new("Smooth", "SMOOTH")
    soften.factor = 0.6
    soften.iterations = smooth_steps
    thin = obj.modifiers.new("Decimate", "DECIMATE")
    evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    thin.ratio = min(1.0, faces / max(len(evaluated.data.polygons) * 2, 1))
    evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    before = set(kit.bm.faces)
    kit.bm.from_mesh(evaluated.data)
    added = [f for f in kit.bm.faces if f not in before]
    bpy.data.objects.remove(obj)
    return kit.paint(added, color)


def _boot_slice(z, back, front, half, toe=1.0, points=26):
    """靴の水平の断面（かかと back からつま先 front まで。つま先側の幅は toe 倍）。"""
    ring = []
    mid, reach = (front + back) / 2, (front - back) / 2
    for i in range(points):
        a = math.tau * i / points
        y = math.sin(a)
        c = math.cos(a)
        wide = half * (1 + (toe - 1) * (y * 0.5 + 0.5))
        # 少し角ばった楕円
        ring.append((math.copysign(abs(c) ** 0.85, c) * wide, mid + math.copysign(abs(y) ** 0.9, y) * reach, z))
    return ring


def build_jump_boots():
    """ジャンプブーツ（高跳び）: 甲の丸い編み上げブーツ。底に跳ねるばね、かかとに小さな白い羽。"""

    def boot(kit, x, angle):
        start = len(kit.bm.faces)
        spring = [(math.cos(t) * 0.062, 0.03 + math.sin(t) * 0.085, 0.022 + 0.052 * t / (math.tau * 2.5))
                  for t in (math.tau * 2.5 * i / 44 for i in range(45))]
        kit.tube(spring, 0.012, pal.BRASS, 6)
        sole = [_boot_slice(0.0, -0.1, 0.19, 0.082, 1.12), _boot_slice(0.006, -0.112, 0.202, 0.094, 1.12),
                _boot_slice(0.018, -0.112, 0.202, 0.094, 1.12), _boot_slice(0.024, -0.1, 0.19, 0.082, 1.12)]
        kit.loft(sole, pal.CREAM_DEEP)
        lift = 0.076
        sole = [[(px, py, pz * 1.7 + lift) for px, py, pz in ring] for ring in sole]
        kit.loft(sole, pal.CREAM)
        z0 = lift + 0.036
        profile = [(0.0, -0.1, 0.188, 0.086, 1.12), (0.02, -0.106, 0.196, 0.092, 1.14), (0.05, -0.106, 0.192, 0.092, 1.12),
                   (0.08, -0.102, 0.172, 0.088, 1.05), (0.105, -0.098, 0.135, 0.084, 1.0), (0.13, -0.094, 0.098, 0.08, 1.0),
                   (0.16, -0.092, 0.082, 0.079, 1.0), (0.2, -0.094, 0.08, 0.082, 1.0), (0.24, -0.098, 0.084, 0.087, 1.0)]
        kit.loft([_boot_slice(z0 + z, bk, fr, half, toe) for z, bk, fr, half, toe in profile], "#d98a4f", 0, "#eaa766")
        # つま先とかかとの当て革
        cap = [(0.004, 0.07, 0.196, 0.094, 1.1), (0.022, 0.072, 0.205, 0.099, 1.1), (0.05, 0.08, 0.2, 0.094, 1.05),
               (0.074, 0.09, 0.18, 0.076, 1.0), (0.086, 0.1, 0.16, 0.05, 1.0)]
        kit.loft([_boot_slice(z0 + z, bk, fr, half, toe) for z, bk, fr, half, toe in cap], "#b96f3f")
        # 履き口のもこもこ
        for k in range(14):
            a = math.tau * k / 14
            kit.ball(0.034, (math.cos(a) * 0.086, -0.007 + math.sin(a) * 0.09, z0 + 0.25), pal.CREAM, (1, 1, 0.95), 0.03, (9, 6))
        kit.turn([(0, z0 + 0.235), (0.07, z0 + 0.235)], "#8a5a3a", 14, (0, -0.007, 0))
        # 編み上げのひもと蝶結び
        for k in range(3):
            z, y = z0 + 0.118 + k * 0.038, 0.118 - k * 0.018
            kit.tube([(-0.05, y - 0.03, z), (0, y, z + 0.012), (0.05, y - 0.03, z)], 0.0095, pal.CREAM, 6)
        for s in (-1, 1):
            kit.ball(0.026, (s * 0.03, 0.092, z0 + 0.218), pal.CREAM, (1.2, 0.5, 0.75), 0, (9, 6))
        # かかとの羽（外側）
        side = 1 if x > 0 else -1
        for k, (length, tilt) in enumerate(((0.2, 38), (0.165, 16), (0.12, -6))):
            faces = kit.ball(length / 2, (0, -length / 2, 0), "#ffffff" if k % 2 == 0 else "#e6f1fa", (0.2, 1, 0.36), 0, (9, 8))
            kit.move(faces, rot(side * -14, "Z") @ rot(-tilt, "X"), (side * 0.1, -0.02, z0 + 0.085 + 0.028 * (2 - k)))
        kit.ball(0.024, (side * 0.104, -0.018, z0 + 0.115), pal.HONEY, (0.6, 1, 1))
        kit.bm.faces.ensure_lookup_table()
        faces = kit.bm.faces[start:]
        kit.move(faces, rot(angle, "Z"), (x, -0.03, 0))

    def build(kit):
        boot(kit, -0.13, 9)
        boot(kit, 0.13, -9)

    craft.export_static("jump_boots", "JumpBoots", build, 81, distance=0.16, strength=0.6)


def build_climbing_gloves():
    """クライミンググローブ（登る）: 指のある丸い革手袋。若葉の毛糸の袖口、手のひらと指先に滑り止め。"""

    def glove(kit, sx):
        start = len(kit.bm.faces)
        fingers = ((-0.068, 0.262, 0.085, -16), (-0.024, 0.285, 0.105, -5), (0.024, 0.285, 0.1, 6), (0.066, 0.258, 0.08, 17))
        shapes = [("ball", 0.1, (0, 0, 0.2), (1.0, 0.56, 1.02), (18, 12)), ("rod", 0.068, (0, 0, 0.09), (0, 0, 0.2), 14)]
        tips = []
        for x, z, length, lean in fingers:
            a = math.radians(lean)
            tip = Vector((x + math.sin(a) * length, 0.012, z + math.cos(a) * length))
            shapes.append(("rod", 0.0335, (x * 0.85, 0, z - 0.06), tip, 12))
            tips.append(tip)
        thumb = Vector((sx * -0.165, 0.03, 0.27))
        shapes.append(("rod", 0.037, (sx * -0.05, 0.0, 0.15), thumb, 12))
        shapes = [("ball", *s[1:]) if s[0] == "ball" else ("rod", *s[1:]) for s in shapes]
        _merge_smooth(kit, shapes, 0.0085, "#c98d5a", 5, 1500)
        # 指先の明るい滑り止め、手のひら（+Y。見える側）の丸い当て布
        for tip in tips + [thumb]:
            kit.ball(0.0345, tip - Vector((0, -0.004, 0.03)), pal.CREAM, (1, 1.02, 0.95), 0, (12, 8))
        for px, pz, r in ((0, 0.18, 0.05), (-0.045, 0.245, 0.02), (0.0, 0.258, 0.021), (0.045, 0.245, 0.02)):
            kit.ball(r, (px, 0.045 if r > 0.03 else 0.04, pz), pal.LEAF_LIGHT, (1.05, 0.42, 0.92), 0, (14, 8))
        # 毛糸の袖口（縦の畝）と折り返し
        for k in range(18):
            a = math.tau * k / 18
            c, n = math.cos(a), math.sin(a)
            kit.tube([(c * 0.066, n * 0.055, 0.0), (c * 0.071, n * 0.06, 0.02), (c * 0.069, n * 0.057, 0.105)],
                     [0.008, 0.0135, 0.0135], pal.LEAF if k % 2 else "#93c476", 6)
        kit.turn([(0, 0.02), (0.066, 0.02), (0.064, 0.1), (0, 0.1)], pal.LEAF_DEEP, 16)
        kit.ring(0.066, 0.019, (0, 0, 0.112), "#fbeed6", 20, 7)
        kit.bm.faces.ensure_lookup_table()
        kit.move(kit.bm.faces[start:], rot(sx * 13, "Y"), (sx * 0.15, 0, 0))

    def build(kit):
        glove(kit, -1)
        glove(kit, 1)

    craft.export_static("climbing_gloves", "ClimbingGloves", build, 82, distance=0.12, strength=0.55, smooth=70)


def build_dash_feather():
    """ダッシュ: 反った大きな羽根（羽枝を 1 本ずつ）と、後ろへ巻く風。"""

    def build(kit):
        def spine(t):
            return Vector((0.05 - 0.3 * t + 0.34 * t * t, 0, 0.03 + 0.54 * t))

        start = len(kit.bm.faces)
        n = 30
        shade = pal.srgb(pal.SKY_DEEP), pal.srgb("#e2f2fc")

        def edge(s, t):
            """羽根の縁。なめらかな紡錘形に、切れ込みを 2 か所。"""
            width = 0.105 * math.sin(math.pi * min(max(t, 0), 1) ** 0.72) ** 0.8 + 0.004
            for cut in ((0.42,) if s > 0 else (0.3, 0.63)):
                width *= 1 - 0.42 * math.exp(-(((t - cut) / 0.018) ** 2))
            at = min(0.17 + 0.83 * t, 1.0)
            up = (spine(at + 0.01) - spine(at - 0.01)).normalized()
            return spine(at) + Vector((s * up.z, 0, -s * up.x)) * width + up * width * 0.55 * (1 - t) ** 0.4

        for s in (-1, 1):
            for face_y in (-1, 1):
                previous = None
                for k in range(n + 1):
                    t = k / n
                    root = spine(0.17 + 0.83 * t)
                    rim = edge(s, t)
                    ridge = 0.004 if k % 2 else 0.0
                    row = [kit.bm.verts.new((p.x, face_y * y, p.z)) for p, y in
                           ((root, 0.011 + ridge), (root.lerp(rim, 0.55), 0.008 + ridge), (rim, 0.0005))]
                    if previous:
                        for i in range(2):
                            f = kit.bm.faces.new((previous[i], previous[i + 1], row[i + 1], row[i]))
                            f.normal_update()
                            if f.normal.y * face_y < 0:
                                f.normal_flip()
                            for loop in f.loops:
                                outer = 0.0 if loop.vert in (previous[0], row[0]) else (0.18 if loop.vert in (previous[1], row[1]) else 0.4)
                                m = min(0.08 + 0.6 * t + outer + (0.07 if k % 2 else 0.0), 1)
                                loop[kit.layer] = tuple(shade[0][i2] + (shade[1][i2] - shade[0][i2]) * m for i2 in range(3)) + (1,)
                    previous = row
        kit.tube([spine(t / 10) for t in range(-1, 11)], [0.013] * 4 + [0.011] * 4 + [0.008, 0.007, 0.005, 0.003], "#fff8ea", 8)
        kit.bm.faces.ensure_lookup_table()
        kit.move(kit.bm.faces[start:], rot(18, "Y"), (0.04, 0, 0.0))
        for z, length, r in ((0.17, 0.24, 0.045), (0.31, 0.32, 0.055), (0.45, 0.2, 0.038)):
            curl = [(-0.13 - length * i / 7, 0, z) for i in range(8)]
            x1 = -0.13 - length
            curl += [(x1 - math.sin(t) * r, 0, z + r - math.cos(t) * r) for t in (math.pi * 1.6 * i / 9 for i in range(1, 10))]
            count = len(curl)
            kit.tube(curl, [0.004 + 0.011 * math.sin(math.pi * (i + 0.6) / count) for i in range(count)], "#eaf6fd", 6)

    craft.export_static("dash_feather", "DashFeather", build, 83, distance=0.1, strength=0.35, ground=False)


# --- 生き物の巣 ----------------------------------------------------------------------


def build_creature_nest():
    """生き物の巣（2026-11-21 本人「巣がどこかもわかりにくい」。docs/adr/0019）: 小枝を編んだ丸い巣に、
    干し草の寝床と若葉を 3 枚。UI が無くても「動物のおうち」と読めるようにする。
    直径 1 m・高さ約 0.3 m で作り、ゲームが巣の箱の大きさに合わせて広げる。見た目だけ（当たり判定なし）なので、
    生き物はふちをまたいで中へ入れる。原点は足もとの真ん中。"""
    import random

    base.reset_scene()
    twig = mat("Twig", pal.WOOD, 0.9)
    twig_dark = mat("TwigDark", pal.WOOD_DARK, 0.9)
    twig_light = mat("TwigLight", pal.WOOD_LIGHT, 0.85)
    straw = mat("Straw", pal.SUN_SOFT, 0.95)
    leaf = mat("Leaf", pal.LEAF, 0.8)
    rng = random.Random(19)

    def build(bm):
        # ふち: ずんぐりした輪（編んだ小枝の芯。濃い木の色）と、底の浅い皿
        pal.torus(bm, 0.4, 0.075, (0, 0, 0.11), 40, 12, 1)
        pal.ellipsoid(bm, 0.44, (0, 0, 0.04), (1.0, 1.0, 0.1), (32, 8), 1)
        # 干し草の寝床（ふちより少し低い、ふっくらした丸）
        pal.ellipsoid(bm, 0.33, (0, 0, 0.09), (1.0, 1.0, 0.22), (28, 10), 3)

        # 編んだ小枝: 芯の表面を、ふちに沿って斜めに巻く（芯の断面の角度 t を進めながら。3 色を混ぜる）
        def on_rim(a, t, lift=0.0):
            reach = 0.4 + (0.088 + lift) * math.cos(t)
            return (math.cos(a) * reach, math.sin(a) * reach, 0.11 + (0.088 + lift) * math.sin(t))

        count = 64
        for k in range(count):
            a = math.tau * k / count + rng.uniform(-0.03, 0.03)
            t = rng.uniform(-1.2, 2.6)  # 外側・上・内側の上のほう（下は地面に隠れる）
            span = rng.uniform(0.28, 0.4)
            turn = rng.choice((-1.0, 1.0)) * rng.uniform(0.3, 0.6)
            radius = rng.uniform(0.014, 0.02)
            index = rng.choice((0, 0, 0, 2))
            pal.capsule(bm, radius, on_rim(a, t, radius * 0.5),
                        on_rim(a + span, t + turn, radius * 0.5), 6, index)
        # はみ出した小枝を数本（手作りらしさ）
        for k in range(7):
            a = math.tau * k / 7 + 0.3
            r0, r1 = 0.42, 0.56
            pal.capsule(bm, 0.014, (math.cos(a) * r0, math.sin(a) * r0, 0.16),
                        (math.cos(a + 0.25) * r1, math.sin(a + 0.25) * r1, 0.2), 6, 1)
        # 若葉 3 枚（ふちに差してある）
        for k, a in enumerate((0.6, 2.5, 4.4)):
            r = 0.46
            faces = pal.ellipsoid(bm, 0.09, (0, 0, 0), (0.45, 1.0, 0.08), (12, 6), 4)
            verts = _verts(faces)
            bmesh.ops.rotate(bm, verts=verts, cent=(0, 0, 0), matrix=rot(25 + k * 8, "X"))
            bmesh.ops.rotate(bm, verts=verts, cent=(0, 0, 0), matrix=rot(math.degrees(a) + 90, "Z"))
            bmesh.ops.translate(bm, verts=verts, vec=(math.cos(a) * r, math.sin(a) * r, 0.22))

    export("creature_nest", "CreatureNest", [part("Nest", [twig, twig_dark, twig_light, straw, leaf],
                                                   build)])


BUILDERS = {
    "goal": lambda: (build_goal_flag(), build_goal_corner()),
    "checkpoint": build_checkpoint_pad,
    "entrance": build_entrance_gate,
    "medal": lambda: (build_vessel_medal(), build_ban_medal()),
    "equipment": lambda: (build_jump_boots(), build_climbing_gloves(), build_dash_feather()),
    "nest": build_creature_nest,
}


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    for name in argv or list(BUILDERS):
        BUILDERS[name]()


if __name__ == "__main__":
    main()
