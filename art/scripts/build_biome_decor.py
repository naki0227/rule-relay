"""ワールド（バイオーム）ごとの飾りを作る（docs/adr/0026）。

    blender -b --factory-startup --python art/scripts/build_biome_decor.py              # 全部
    blender -b --factory-startup --python art/scripts/build_biome_decor.py -- cactus    # 一部（BUILDERS）

方針:
- 1 つの飾りはマテリアル 3 つまで（MultiMesh で並べると、マテリアルの数だけ描画の呼び出しが増える）。
- 当たり判定はゲーム側（src/stages/hub_props.gd の SHAPES）。大きさを変えたら SHAPES も直す
  （tests/integration/test_hub_layout.gd の test_collision_boxes_match_the_models が確かめる）。
- 足もとの小物（dry_shrub・shell・fern・bloom・cloud_tuft・cog・glow_bud）は高さ 0.35 m まで。当たり判定なし。
  ステージの遊び場の上にも置くので、立てそうな平らな面や、照準をさえぎる大きさにしない。
- 色は palette.py だけから取る。大きな面に鮮やかな赤・だいだいは使わない（禁止と選択の色）。
- 原点は足もと、正面は +Y（Godot の -Z）。乱数は固定シード。
"""

import math
import random
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_assets as base  # noqa: E402
import palette as pal  # noqa: E402
from palette import rot  # noqa: E402


def mat(name, color, roughness=0.8, emission=None, strength=0.0, metallic=0.0):
    return base.material(name, color, roughness, metallic=metallic, emission=emission,
                         strength=strength)


def export(file_name, root_name, build, mats, smooth=55):
    base.reset_scene()
    materials = [m() for m in mats]
    bm = bmesh.new()
    build(bm)
    obj = base.mesh_object(root_name, bm, materials, smooth_angle=smooth)
    root = bpy.data.objects.new(root_name + "Root", None)
    bpy.context.collection.objects.link(root)
    obj.parent = root
    dims = obj.dimensions
    print(f"size {file_name}: {dims.x:.2f} x {dims.y:.2f} x {dims.z:.2f}")
    base.save_and_export(file_name, [root, obj])


def _verts(faces):
    return list({v for f in faces for v in f.verts})


def _move(bm, faces, matrix=None, offset=(0, 0, 0)):
    verts = _verts(faces)
    if matrix is not None:
        bmesh.ops.transform(bm, matrix=matrix, verts=verts)
    bmesh.ops.translate(bm, vec=Vector(offset), verts=verts)


def _wobble(bm, faces, amount, seed):
    rng = random.Random(seed)
    for v in _verts(faces):
        v.co += Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))) * amount


def _leaf(bm, length, width, at, yaw, droop, index):
    """平たい葉（楕円体をつぶして傾ける）。"""
    faces = pal.ellipsoid(bm, 1.0, (length * 0.5, 0, 0), (length * 0.5, width, 0.035), (12, 6), index)
    _move(bm, faces, rot(droop, "Y"))
    _move(bm, faces, rot(yaw, "Z"), at)
    return faces


# --- 砂漠（W2） ---------------------------------------------------------------------


def build_cactus():
    """柱サボテン: 太い幹と腕 2 本、てっぺんに淡い黄色の花。"""

    def build(bm):
        pal.capsule(bm, 0.24, (0, 0, 0), (0, 0, 1.95), 16, 0)
        for sx, z0, z1, reach in ((1, 0.75, 1.45, 0.42), (-1, 1.0, 1.6, 0.38)):
            pal.capsule(bm, 0.13, (0, 0, z0), (sx * reach, 0, z0), 12, 0)
            pal.capsule(bm, 0.13, (sx * reach, 0, z0), (sx * reach, 0, z1), 12, 0)
        for k in range(8):  # うね（明るい筋）
            a = math.tau * k / 8
            pal.capsule(bm, 0.035, (math.cos(a) * 0.22, math.sin(a) * 0.22, 0.15),
                        (math.cos(a) * 0.22, math.sin(a) * 0.22, 1.8), 6, 1)
        pal.ellipsoid(bm, 0.09, (0, 0, 2.0), (1, 1, 0.6), (12, 6), 2)

    export("decor_cactus", "DecorCactus", build, [
        lambda: mat("Cactus", pal.CACTUS, 0.85),
        lambda: mat("CactusLight", pal.CACTUS_LIGHT, 0.85),
        lambda: mat("Bloom", pal.RAINBOW_PEACH, 0.6),
    ], smooth=50)


def build_sand_arch():
    """砂岩の岩: 2 本の柱に岩が渡った低い形（くぐれる門に見せない。すき間は狭い）。"""

    def build(bm):
        for sx in (-1, 1):
            for k, (w, h) in enumerate(((0.95, 0.7), (0.85, 0.65), (0.78, 0.6))):
                z = 0.35 + k * 0.62
                pal.rounded_box(bm, (w, 0.8, h), (sx * 0.72, 0, z), 0.16, 2, k % 2)
        top = pal.rounded_box(bm, (2.4, 0.85, 0.55), (0, 0, 2.15), 0.2, 2, 0)
        _wobble(bm, top, 0.03, 4)
        pal.rounded_box(bm, (1.9, 0.7, 0.18), (0, 0, 2.45), 0.08, 2, 2)

    export("decor_sand_arch", "DecorSandArch", build, [
        lambda: mat("Sandstone", pal.DESERT_STONE, 0.9),
        lambda: mat("SandstoneDeep", pal.DESERT_STONE_DEEP, 0.9),
        lambda: mat("Sand", pal.DESERT_SAND, 0.9),
    ], smooth=40)


def build_sand_pillar():
    """砂岩の柱（積み重なった岩。上ほど細い）。"""

    def build(bm):
        rng = random.Random(11)
        z = 0.0
        for k, (r, h) in enumerate(((0.52, 0.55), (0.46, 0.5), (0.4, 0.5), (0.44, 0.35), (0.3, 0.3))):
            faces = pal.lathe(bm, pal.rounded_profile(r, h, 0.12, bottom=z), 10, k % 2)
            _wobble(bm, faces, 0.02, rng.randint(0, 99))
            z += h
        pal.lathe(bm, pal.rounded_profile(0.36, 0.1, 0.04, bottom=z), 10, 2)

    export("decor_sand_pillar", "DecorSandPillar", build, [
        lambda: mat("Sandstone", pal.DESERT_STONE, 0.9),
        lambda: mat("SandstoneDeep", pal.DESERT_STONE_DEEP, 0.9),
        lambda: mat("Sand", pal.DESERT_SAND, 0.9),
    ], smooth=35)


def build_dry_shrub():
    """乾いた低い草（足もとの小物）。"""

    def build(bm):
        rng = random.Random(5)
        for i in range(10):
            a = rng.uniform(0, math.tau)
            h = rng.uniform(0.18, 0.3)
            tilt = Matrix.Rotation(a, 4, "Z") @ Matrix.Rotation(rng.uniform(0.3, 0.7), 4, "X")
            verts, _ = base.add_cylinder(bm, 0.018, 0.004, h, 4, (0, 0, 0), i % 2, matrix=tilt)
            bmesh.ops.translate(bm, vec=Vector((0, 0, h * 0.4)), verts=verts)

    export("decor_dry_shrub", "DecorDryShrub", build, [
        lambda: mat("DryGrass", pal.DRY_GRASS, 0.9),
        lambda: mat("DryGrassDeep", pal.DESERT_STONE_DEEP, 0.9),
    ], smooth=None)


# --- 海（W3） -----------------------------------------------------------------------


def build_palm():
    """ヤシ: 少し傾いた節のある幹と、垂れた葉。"""

    def build(bm):
        segments = 7
        for k in range(segments):
            t0, t1 = k / segments, (k + 1) / segments
            p0 = Vector((0.35 * t0 * t0, 0, 2.7 * t0))
            p1 = Vector((0.35 * t1 * t1, 0, 2.7 * t1))
            r = 0.17 - 0.06 * t0
            pal.capsule(bm, r, p0, p1, 10, 0)
        top = Vector((0.35, 0, 2.75))
        for k in range(8):
            _leaf(bm, 1.25, 0.2, top, k * 45 + 10, 28 + (k % 2) * 10, 1 + k % 2)
        for k in range(3):
            a = math.tau * k / 3
            pal.ellipsoid(bm, 0.1, top + Vector((math.cos(a) * 0.12, math.sin(a) * 0.12, -0.12)),
                          (1, 1, 1), (10, 6), 0)

    export("decor_palm", "DecorPalm", build, [
        lambda: mat("PalmTrunk", pal.PALM_TRUNK, 0.9),
        lambda: mat("PalmLeaf", pal.PALM_LEAF, 0.8),
        lambda: mat("PalmLeafLight", pal.PALM_LEAF_LIGHT, 0.8),
    ], smooth=50)


def build_shell():
    """巻き貝とヒトデ（足もとの小物）。"""

    def build(bm):
        for k in range(5):
            r = 0.09 * (1.0 - k * 0.16)
            pal.ellipsoid(bm, r, (k * 0.025, 0, 0.04 + k * 0.03), (1, 1, 0.8), (12, 6), k % 2)
        for k in range(5):
            a = math.tau * k / 5
            arm = pal.ellipsoid(bm, 1.0, (0.06, 0, 0), (0.07, 0.025, 0.018), (8, 4), 1)
            _move(bm, arm, rot(math.degrees(a), "Z"), (0.22, 0.08, 0.02))

    export("decor_shell", "DecorShell", build, [
        lambda: mat("Shell", pal.SHELL, 0.5),
        lambda: mat("ShellPink", pal.SHELL_PINK, 0.6),
    ])


def build_boat():
    """浜に上げた小舟（空色の帯）。"""

    def build(bm):
        hull = pal.ellipsoid(bm, 1.0, (0, 0, 0.32), (1.0, 0.42, 0.34), (24, 10), 0)
        # 上半分を平らに切ったように見せる: 上の頂点を下げる
        for v in _verts(hull):
            if v.co.z > 0.5:
                v.co.z = 0.5 + (v.co.z - 0.5) * 0.15
        pal.torus(bm, 1.0, 0.035, (0, 0, 0.5), 32, 6, 2,
                  matrix=Matrix.Diagonal((1.0, 0.42, 1.0, 1.0)))
        for x in (-0.35, 0.3):
            pal.rounded_box(bm, (0.12, 0.72, 0.06), (x, 0, 0.45), 0.02, 2, 1)
        pal.capsule(bm, 0.03, (0.1, 0.15, 0.5), (0.7, 0.55, 0.6), 8, 1)

    export("decor_boat", "DecorBoat", build, [
        lambda: mat("Wood", pal.WOOD, 0.8),
        lambda: mat("WoodLight", pal.WOOD_LIGHT, 0.8),
        lambda: mat("Stripe", pal.SKY, 0.6),
    ])


# --- 森（W4） -----------------------------------------------------------------------


def build_big_tree():
    """森の大きな木: 太い幹と根、深い緑の葉を何段も重ねる。"""

    def build(bm):
        base.add_cylinder(bm, 0.38, 0.22, 2.4, 10, (0, 0, 1.2), 0)
        for k in range(5):
            a = math.tau * k / 5
            pal.capsule(bm, 0.1, (math.cos(a) * 0.15, math.sin(a) * 0.15, 0.35),
                        (math.cos(a) * 0.55, math.sin(a) * 0.55, 0.0), 8, 0)
        rng = random.Random(23)
        for i, (x, y, z, r) in enumerate(((0, 0, 2.6, 1.05), (0.55, 0.2, 2.35, 0.7),
                                          (-0.5, -0.25, 2.45, 0.75), (0.1, -0.5, 2.9, 0.7),
                                          (-0.1, 0.4, 3.4, 0.72), (0, 0, 3.9, 0.55))):
            faces = pal.ellipsoid(bm, r, (x, y, z), (1, 1, 0.85), (16, 10), 1 + i % 2)
            _wobble(bm, faces, 0.03, rng.randint(0, 99))

    export("decor_big_tree", "DecorBigTree", build, [
        lambda: mat("Bark", pal.FOREST_BARK, 0.9),
        lambda: mat("Leaves", pal.FOREST_LEAF, 0.85),
        lambda: mat("LeavesLight", pal.FOREST_LEAF_LIGHT, 0.85),
    ], smooth=60)


def build_mushroom():
    """大きなきのこ（笠は淡い茶。赤にしない）と、根もとの小さなきのこ。"""

    def build(bm):
        pal.lathe(bm, [(0, 0), (0.2, 0), (0.17, 0.4), (0.15, 0.85), (0, 0.85)], 14, 1)
        cap = [(0, 0.78), (0.62, 0.8), (0.66, 0.88), (0.55, 1.05), (0.32, 1.22), (0, 1.28)]
        pal.lathe(bm, cap, 20, 0)
        for k in range(6):
            a = math.tau * k / 6
            pal.ellipsoid(bm, 0.06, (math.cos(a) * 0.38, math.sin(a) * 0.38, 1.1), (1, 1, 0.5),
                          (8, 4), 2)
        pal.lathe(bm, [(0, 0), (0.06, 0), (0.05, 0.2), (0, 0.2)], 8, 1, (0.4, 0.2, 0))
        pal.lathe(bm, [(0, 0.17), (0.15, 0.18), (0.1, 0.27), (0, 0.29)], 10, 0, (0.4, 0.2, 0))

    export("decor_mushroom", "DecorMushroom", build, [
        lambda: mat("Cap", pal.MUSHROOM_CAP, 0.7),
        lambda: mat("Stalk", pal.CREAM, 0.8),
        lambda: mat("Dot", pal.MUSHROOM_DOT, 0.6),
    ])


def build_fern():
    """シダ（足もとの小物）。"""

    def build(bm):
        for k in range(7):
            _leaf(bm, 0.42, 0.06, (0, 0, 0.04), k * 51, -35 + (k % 3) * 8, k % 2)

    export("decor_fern", "DecorFern", build, [
        lambda: mat("Fern", pal.FERN, 0.85),
        lambda: mat("FernLight", pal.LEAF_LIGHT, 0.85),
    ])


# --- 花（W5） -----------------------------------------------------------------------


def build_flower_bush():
    """こんもりした花の茂み（桃色と薄紫の花）。"""

    def build(bm):
        rng = random.Random(31)
        for x, y, z, r in ((0, 0, 0.55, 0.55), (0.3, 0.15, 0.4, 0.38), (-0.28, -0.12, 0.42, 0.4),
                           (0.05, -0.3, 0.75, 0.32)):
            faces = pal.ellipsoid(bm, r, (x, y, z), (1, 1, 0.85), (16, 10), 0)
            _wobble(bm, faces, 0.02, rng.randint(0, 99))
        for k in range(16):
            a = rng.uniform(0, math.tau)
            up = rng.uniform(0.15, 1.0)
            r = 0.55 * math.sqrt(1 - up * up * 0.6)
            at = (math.cos(a) * r, math.sin(a) * r, 0.5 + up * 0.5)
            pal.ellipsoid(bm, 0.07, at, (1, 1, 0.7), (8, 5), 1 + k % 2)

    export("decor_flower_bush", "DecorFlowerBush", build, [
        lambda: mat("Leaves", pal.BLOOM_LEAF, 0.85),
        lambda: mat("BloomPink", pal.BLOOM_PINK, 0.6),
        lambda: mat("BloomLilac", pal.BLOOM_LILAC, 0.6),
    ], smooth=60)


def build_trellis():
    """花のからまる棚（2 本の柱と横木。くぐれる門に見せないよう柱の間は葉で埋める）。"""

    def build(bm):
        for sx in (-1, 1):
            pal.rounded_box(bm, (0.14, 0.14, 2.2), (sx * 0.8, 0, 1.1), 0.04, 2, 0)
        for z in (0.7, 1.4, 2.15):
            pal.rounded_box(bm, (1.8, 0.1, 0.08), (0, 0, z), 0.03, 2, 0)
        rng = random.Random(41)
        for k in range(26):
            at = (rng.uniform(-0.8, 0.8), rng.uniform(-0.12, 0.12), rng.uniform(0.25, 2.25))
            pal.ellipsoid(bm, rng.uniform(0.1, 0.16), at, (1, 0.6, 1), (8, 5), 1)
        for k in range(14):
            at = (rng.uniform(-0.8, 0.8), rng.uniform(-0.16, 0.16), rng.uniform(0.4, 2.25))
            pal.ellipsoid(bm, 0.07, at, (1, 1, 0.8), (8, 5), 2)

    export("decor_trellis", "DecorTrellis", build, [
        lambda: mat("Trellis", pal.TRELLIS, 0.8),
        lambda: mat("Leaves", pal.BLOOM_LEAF, 0.85),
        lambda: mat("BloomPink", pal.BLOOM_PINK, 0.6),
    ])


def build_bloom():
    """桃色と薄紫の小さな花の群れ（足もとの小物）。"""

    def build(bm):
        rng = random.Random(53)
        for k in range(5):
            x, y = rng.uniform(-0.15, 0.15), rng.uniform(-0.15, 0.15)
            h = rng.uniform(0.14, 0.24)
            base.add_cylinder(bm, 0.01, 0.01, h, 4, (x, y, h / 2), 0)
            for p in range(5):
                a = math.tau * p / 5
                pal.ellipsoid(bm, 0.028, (x + math.cos(a) * 0.03, y + math.sin(a) * 0.03, h),
                              (1, 1, 0.4), (6, 4), 1 + k % 2)

    export("decor_bloom", "DecorBloom", build, [
        lambda: mat("Stem", pal.BLOOM_LEAF, 0.9),
        lambda: mat("BloomPink", pal.BLOOM_PINK, 0.6),
        lambda: mat("BloomLilac", pal.BLOOM_LILAC, 0.6),
    ])


# --- 雪（W6） -----------------------------------------------------------------------


def build_snow_pine():
    """雪をかぶった針葉樹（段になった葉の上に雪）。"""

    def build(bm):
        base.add_cylinder(bm, 0.16, 0.1, 0.8, 8, (0, 0, 0.4), 2)
        for k, (r, z, h) in enumerate(((0.95, 0.5, 1.1), (0.75, 1.15, 1.0), (0.52, 1.8, 0.9),
                                       (0.3, 2.4, 0.7))):
            base.add_cylinder(bm, r, 0.05, h, 12, (0, 0, z + h / 2), 0)
            snow = pal.lathe(bm, [(0, z + h * 0.62), (r * 0.42, z + h * 0.6),
                                  (r * 0.34, z + h * 0.7), (0, z + h * 0.88)], 12, 1)
            _wobble(bm, snow, 0.01, k)
        pal.ellipsoid(bm, 0.14, (0, 0, 3.05), (1, 1, 1.2), (10, 6), 1)

    export("decor_snow_pine", "DecorSnowPine", build, [
        lambda: mat("Pine", pal.PINE, 0.85),
        lambda: mat("Snow", pal.SNOW, 0.7),
        lambda: mat("Bark", pal.WOOD_DARK, 0.9),
    ], smooth=30)


def build_ice_crystal():
    """氷の結晶の群れ（六角の柱）。"""

    def build(bm):
        for k, (x, y, h, r, tilt) in enumerate(((0, 0, 1.35, 0.2, 0), (0.25, 0.1, 0.9, 0.15, 18),
                                                (-0.22, 0.12, 1.0, 0.15, -16),
                                                (0.05, -0.24, 0.7, 0.12, 22))):
            prism = [(0, 0), (r, 0), (r, h * 0.78), (0, h)]
            faces = pal.lathe(bm, prism, 6, k % 2)
            _move(bm, faces, rot(tilt, "X" if k % 2 else "Y"), (x, y, 0))
        pal.ellipsoid(bm, 0.32, (0, 0, 0.02), (1.3, 1.1, 0.25), (12, 6), 2)

    export("decor_ice_crystal", "DecorIceCrystal", build, [
        lambda: mat("Ice", pal.ICE, 0.15, emission=pal.ICE, strength=0.25),
        lambda: mat("IceLight", pal.ICE_LIGHT, 0.1, emission=pal.ICE_LIGHT, strength=0.3),
        lambda: mat("Snow", pal.SNOW, 0.7),
    ], smooth=None)


# --- 雲と虹（W7） -------------------------------------------------------------------


def build_cloud_puff():
    """地面に降りた雲のかたまり。"""

    def build(bm):
        for i, (x, y, z, r) in enumerate(((0, 0, 0.5, 0.6), (0.5, 0.1, 0.38, 0.42),
                                          (-0.48, -0.08, 0.4, 0.45), (0.1, 0.35, 0.36, 0.38),
                                          (0.05, -0.05, 0.95, 0.38))):
            pal.ellipsoid(bm, r, (x, y, z), (1, 1, 0.82), (16, 10), i % 2)

    export("decor_cloud_puff", "DecorCloudPuff", build, [
        lambda: mat("Cloud", pal.CLOUD, 0.95, emission=pal.CLOUD_SHADE, strength=0.2),
        lambda: mat("CloudShade", pal.CLOUD_SHADE, 0.95),
    ], smooth=70)


def build_rainbow_crystal():
    """淡い虹の色の結晶（桃 → 若葉 → 薄紫）。"""

    def build(bm):
        for k, (x, y, h, r, tilt) in enumerate(((0, 0, 1.45, 0.2, 0), (0.24, 0.08, 1.0, 0.15, 20),
                                                (-0.22, 0.1, 1.1, 0.15, -18),
                                                (0.04, -0.22, 0.8, 0.13, 24))):
            prism = [(0, 0), (r, 0), (r, h * 0.75), (0, h)]
            faces = pal.lathe(bm, prism, 5, k % 3)
            _move(bm, faces, rot(tilt, "X" if k % 2 else "Y"), (x, y, 0))

    export("decor_rainbow_crystal", "DecorRainbowCrystal", build, [
        lambda: mat("CrystalPink", pal.RAINBOW_PINK, 0.2, emission=pal.RAINBOW_PINK, strength=0.35),
        lambda: mat("CrystalMint", pal.RAINBOW_MINT, 0.2, emission=pal.RAINBOW_MINT, strength=0.35),
        lambda: mat("CrystalLilac", pal.RAINBOW_LILAC, 0.2, emission=pal.RAINBOW_LILAC,
                    strength=0.35),
    ], smooth=None)


def build_cloud_tuft():
    """小さな雲のわた（足もとの小物）。"""

    def build(bm):
        for i, (x, y, z, r) in enumerate(((0, 0, 0.1, 0.14), (0.13, 0.04, 0.08, 0.1),
                                          (-0.12, -0.03, 0.08, 0.1))):
            pal.ellipsoid(bm, r, (x, y, z), (1, 1, 0.8), (10, 6), 0)

    export("decor_cloud_tuft", "DecorCloudTuft", build, [
        lambda: mat("Cloud", pal.CLOUD, 0.95, emission=pal.CLOUD_SHADE, strength=0.2),
    ], smooth=70)


# --- からくり（O1） -----------------------------------------------------------------


def _gear(bm, radius, thickness, teeth, index, hub_index):
    """Z 軸まわりの歯車（中心が原点）。"""
    pal.lathe(bm, pal.rounded_profile(radius, thickness, 0.03, bottom=-thickness / 2), 32, index)
    for k in range(teeth):
        a = math.tau * k / teeth
        tooth = pal.rounded_box(bm, (radius * 0.24, radius * 0.18, thickness * 0.9),
                                (0, 0, 0), 0.02, 1, index)
        _move(bm, tooth, rot(math.degrees(a), "Z"),
              (math.cos(a) * radius * 1.06, math.sin(a) * radius * 1.06, 0))
    pal.lathe(bm, pal.rounded_profile(radius * 0.3, thickness * 1.5, 0.03,
                                      bottom=-thickness * 0.75), 20, hub_index)
    for k in range(4):
        a = math.tau * k / 4 + math.pi / 4
        hole = pal.ellipsoid(bm, radius * 0.16, (0, 0, 0), (1, 1, 0.2), (10, 4), hub_index)
        _move(bm, hole, None, (math.cos(a) * radius * 0.6, math.sin(a) * radius * 0.6,
                               thickness * 0.5))


def build_gear():
    """立てた大きな歯車（台に半分埋まる）。"""

    def build(bm):
        _gear(bm, 0.9, 0.28, 12, 0, 1)
        _move(bm, list(bm.faces), rot(90, "X"), (0, 0, 1.05))
        pal.rounded_box(bm, (1.5, 0.5, 0.35), (0, 0, 0.17), 0.06, 2, 2)

    export("decor_gear", "DecorGear", build, [
        lambda: mat("Brass", pal.BRASS, 0.45, metallic=0.6),
        lambda: mat("BrassDeep", pal.BRASS_DEEP, 0.5, metallic=0.5),
        lambda: mat("Iron", pal.IRON, 0.6, metallic=0.4),
    ])


def build_pipe():
    """縦の管と曲がった管、弁の輪。"""

    def build(bm):
        for x, h in ((-0.35, 1.9), (0.0, 1.5), (0.35, 1.7)):
            pal.capsule(bm, 0.13, (x, 0, 0), (x, 0, h), 14, 0)
            pal.torus(bm, 0.15, 0.03, (x, 0, 0.3), 16, 6, 1)
            pal.torus(bm, 0.15, 0.03, (x, 0, h - 0.25), 16, 6, 1)
        pal.capsule(bm, 0.11, (-0.35, 0, 1.6), (0.35, 0, 1.6), 12, 0)
        pal.torus(bm, 0.2, 0.03, (0, 0.16, 1.0), 16, 6, 2, matrix=rot(90, "X"))
        pal.capsule(bm, 0.02, (-0.2, 0.16, 1.0), (0.2, 0.16, 1.0), 6, 2)
        pal.rounded_box(bm, (1.15, 0.45, 0.16), (0, 0, 0.08), 0.04, 2, 2)

    export("decor_pipe", "DecorPipe", build, [
        lambda: mat("Brass", pal.BRASS, 0.45, metallic=0.6),
        lambda: mat("BrassDeep", pal.BRASS_DEEP, 0.5, metallic=0.5),
        lambda: mat("Iron", pal.IRON, 0.6, metallic=0.4),
    ])


def build_cog():
    """地面に転がる小さな歯車（足もとの小物）。"""

    def build(bm):
        _gear(bm, 0.16, 0.05, 8, 0, 1)
        bmesh.ops.translate(bm, vec=Vector((0, 0, 0.04)), verts=list(bm.verts))

    export("decor_cog", "DecorCog", build, [
        lambda: mat("Brass", pal.BRASS, 0.45, metallic=0.6),
        lambda: mat("Iron", pal.IRON, 0.6, metallic=0.4),
    ])


# --- 夜（O2） -----------------------------------------------------------------------


def build_crescent_lamp():
    """三日月の灯り（細い柱の上に、淡く光る三日月）。"""

    def build(bm):
        pal.lathe(bm, pal.rounded_profile(0.2, 0.12, 0.04), 16, 0)
        pal.capsule(bm, 0.05, (0, 0, 0.1), (0, 0, 1.75), 12, 0)
        moon = pal.torus(bm, 0.28, 0.08, (0, 0, 0), 20, 8, 1, arc=math.radians(230))
        _move(bm, moon, rot(90, "X"), (0, 0, 0))
        _move(bm, moon, rot(-25, "Y"), (0.05, 0, 2.02))
        pal.ellipsoid(bm, 0.05, (0.1, 0, 2.05), (1, 1, 1), (8, 5), 1)

    export("decor_crescent_lamp", "DecorCrescentLamp", build, [
        lambda: mat("NightMetal", pal.NIGHT_METAL, 0.5, metallic=0.4),
        lambda: mat("MoonGlow", pal.MOON_GLOW, 0.4, emission=pal.MOON_GLOW, strength=2.0),
    ])


def build_star_crystal():
    """岩の上の星の結晶（淡く光る）。"""

    def build(bm):
        rock = pal.ellipsoid(bm, 0.42, (0, 0, 0.18), (1.1, 1.0, 0.6), (12, 8), 0)
        _wobble(bm, rock, 0.03, 9)
        points = []
        for k in range(10):
            a = math.tau * k / 10 + math.pi / 2
            r = 0.36 if k % 2 == 0 else 0.15
            points.append((math.cos(a) * r, math.sin(a) * r))
        star = pal.extrude_outline(bm, points, 0.12, -0.06, 1, bevel=0.02)
        _move(bm, star, rot(90, "X"), (0, 0, 0.82))
        pal.lathe(bm, [(0, 0.3), (0.05, 0.3), (0.04, 0.5), (0, 0.5)], 6, 0)

    export("decor_star_crystal", "DecorStarCrystal", build, [
        lambda: mat("NightRock", pal.NIGHT_ROCK, 0.8),
        lambda: mat("StarGlow", pal.STAR_GLOW, 0.3, emission=pal.STAR_GLOW, strength=1.6),
    ], smooth=None)


def build_glow_bud():
    """淡く光るつぼみ（足もとの小物）。"""

    def build(bm):
        rng = random.Random(61)
        for k in range(4):
            x, y = rng.uniform(-0.12, 0.12), rng.uniform(-0.12, 0.12)
            h = rng.uniform(0.12, 0.22)
            base.add_cylinder(bm, 0.012, 0.01, h, 4, (x, y, h / 2), 0)
            pal.ellipsoid(bm, 0.04, (x, y, h + 0.02), (1, 1, 1.3), (8, 5), 1)

    export("decor_glow_bud", "DecorGlowBud", build, [
        lambda: mat("Stem", pal.NIGHT_ROCK, 0.9),
        lambda: mat("Glow", pal.GLOW_TEAL, 0.4, emission=pal.GLOW_TEAL, strength=1.4),
    ])


# --- 温室（O3） ---------------------------------------------------------------------


def build_potted_plant():
    """石の大きな鉢に、大きな葉の植物（素焼きのだいだいは使わない）。"""

    def build(bm):
        pot = [(0.0, 0.0), (0.26, 0.0), (0.3, 0.04), (0.38, 0.5), (0.42, 0.54), (0.42, 0.6),
               (0.36, 0.62), (0.0, 0.6)]
        pal.lathe(bm, pot, 20, 0)
        rng = random.Random(71)
        for k in range(9):
            yaw = k * 40 + rng.uniform(-10, 10)
            _leaf(bm, rng.uniform(0.55, 0.8), 0.17, (0, 0, 0.6 + rng.uniform(0.0, 0.35)), yaw,
                  -rng.uniform(25, 55), 1 + k % 2)

    export("decor_potted_plant", "DecorPottedPlant", build, [
        lambda: mat("PotStone", pal.POT_STONE, 0.85),
        lambda: mat("Leaves", pal.HOUSE_LEAF, 0.8),
        lambda: mat("LeavesLight", pal.HOUSE_LEAF_LIGHT, 0.8),
    ])


def build_glass_frame():
    """温室のガラスの枠（白い枠と淡いガラス。1 枚の立てた板）。"""

    def build(bm):
        w, h = 2.0, 2.3
        pal.rounded_box(bm, (w, 0.2, 0.22), (0, 0, 0.11), 0.05, 2, 0)
        for x in (-w / 2, 0.0, w / 2):
            pal.rounded_box(bm, (0.08, 0.1, h), (x, 0, h / 2 + 0.1), 0.02, 2, 0)
        for z in (0.9, 1.65, h + 0.1):
            pal.rounded_box(bm, (w, 0.1, 0.07), (0, 0, z), 0.02, 2, 0)
        pal.rounded_box(bm, (w - 0.06, 0.03, h - 0.15), (0, 0, h / 2 + 0.15), 0.01, 1, 1)
        for x in (-0.6, 0.55):
            _leaf(bm, 0.5, 0.14, (x, 0.12, 0.2), 90, -60, 2)

    export("decor_glass_frame", "DecorGlassFrame", build, [
        lambda: mat("Frame", pal.FRAME, 0.6),
        lambda: mat("Glass", pal.GLASS, 0.08, emission=pal.GLASS, strength=0.15),
        lambda: mat("Leaves", pal.HOUSE_LEAF, 0.8),
    ])


# --- 沼（W4 の奥）・火の山（W7）・城（W5） ---------------------------------------------


def build_dead_tree():
    """ねじれた枯れ木（沼）。葉は無く、枝から苔が垂れる。"""

    def build(bm):
        points = [(0, 0, 0), (0.12, 0.05, 0.7), (-0.06, 0.02, 1.4), (0.1, -0.05, 2.1), (0.02, 0, 2.8)]
        for k in range(4):
            pal.capsule(bm, 0.27 - k * 0.05, points[k], points[k + 1], 9, 0)
        for k in range(5):
            a = math.tau * k / 5
            pal.capsule(bm, 0.09, (math.cos(a) * 0.12, math.sin(a) * 0.12, 0.3),
                        (math.cos(a) * 0.5, math.sin(a) * 0.5, 0.0), 7, 0)
        for k in range(6):
            a = k * 2.4
            z = 1.5 + k * 0.22
            elbow = (math.cos(a) * 0.55, math.sin(a) * 0.55, z + 0.25)
            tip = (math.cos(a + 0.6) * 0.95, math.sin(a + 0.6) * 0.95, z + 0.75)
            pal.capsule(bm, 0.07, (0, 0, z), elbow, 7, 0)
            pal.capsule(bm, 0.04, elbow, tip, 6, 0)
            pal.capsule(bm, 0.035, elbow, (elbow[0], elbow[1], z - 0.25), 5, 1)

    export("decor_dead_tree", "DecorDeadTree", build, [
        lambda: mat("DeadBark", pal.SWAMP_BARK, 0.95),
        lambda: mat("HangingMoss", pal.SWAMP_MOSS, 0.95),
    ], smooth=50)


def build_basalt():
    """六角の岩の柱の束（火の山）。"""

    def build(bm):
        spots = ((0, 0, 1.9), (0.42, 0.05, 1.4), (-0.38, 0.12, 1.6), (0.18, 0.4, 1.1),
                 (-0.18, -0.38, 1.25), (0.3, -0.36, 0.75), (-0.5, -0.28, 0.6))
        for k, (x, y, h) in enumerate(spots):
            base.add_cylinder(bm, 0.24, 0.22, h, 6, (x, y, h / 2), k % 2)

    export("decor_basalt", "DecorBasalt", build, [
        lambda: mat("Basalt", pal.BASALT, 0.85),
        lambda: mat("BasaltLight", pal.BASALT_LIGHT, 0.85),
    ], smooth=None)


def build_banner():
    """城の旗ざお（石の台・木のさお・藍の旗と金の縁）。"""

    def build(bm):
        pal.rounded_box(bm, (0.6, 0.6, 0.3), (0, 0, 0.15), 0.05, 2, 0)
        base.add_cylinder(bm, 0.05, 0.05, 2.6, 8, (0, 0, 1.5), 1)
        pal.rounded_box(bm, (0.95, 0.07, 0.07), (0, 0.08, 2.65), 0.02, 2, 1)
        pal.rounded_box(bm, (0.78, 0.04, 1.35), (0, 0.1, 1.95), 0.01, 1, 2)
        pal.rounded_box(bm, (0.78, 0.05, 0.1), (0, 0.1, 1.27), 0.01, 1, 1)
        pal.ellipsoid(bm, 0.09, (0, 0, 2.85), (1, 1, 1), (10, 6), 1)

    export("decor_banner", "DecorBanner", build, [
        lambda: mat("CastleStone", pal.CASTLE_STONE, 0.85),
        lambda: mat("BannerGold", pal.CASTLE_GOLD, 0.5),
        lambda: mat("BannerCloth", pal.CASTLE_BLUE, 0.85),
    ])


def build_topiary():
    """城の庭の刈り込んだ木（石の鉢・球を三つ重ねる）。"""

    def build(bm):
        pal.lathe(bm, [(0, 0), (0.36, 0), (0.44, 0.45), (0.38, 0.45), (0, 0.4)], 16, 0)
        base.add_cylinder(bm, 0.06, 0.05, 1.5, 8, (0, 0, 1.1), 1)
        for z, r in ((0.85, 0.5), (1.5, 0.38), (1.98, 0.26)):
            pal.ellipsoid(bm, r, (0, 0, z), (1, 1, 0.92), (16, 10), 2)

    export("decor_topiary", "DecorTopiary", build, [
        lambda: mat("CastleStone", pal.CASTLE_STONE, 0.85),
        lambda: mat("Bark", pal.FOREST_BARK, 0.9),
        lambda: mat("Clipped", pal.CASTLE_HEDGE, 0.9),
    ])


BUILDERS = {
    "dead_tree": build_dead_tree,
    "basalt": build_basalt,
    "banner": build_banner,
    "topiary": build_topiary,
    "cactus": build_cactus,
    "sand_arch": build_sand_arch,
    "sand_pillar": build_sand_pillar,
    "dry_shrub": build_dry_shrub,
    "palm": build_palm,
    "shell": build_shell,
    "boat": build_boat,
    "big_tree": build_big_tree,
    "mushroom": build_mushroom,
    "fern": build_fern,
    "flower_bush": build_flower_bush,
    "trellis": build_trellis,
    "bloom": build_bloom,
    "snow_pine": build_snow_pine,
    "ice_crystal": build_ice_crystal,
    "cloud_puff": build_cloud_puff,
    "rainbow_crystal": build_rainbow_crystal,
    "cloud_tuft": build_cloud_tuft,
    "gear": build_gear,
    "pipe": build_pipe,
    "cog": build_cog,
    "crescent_lamp": build_crescent_lamp,
    "star_crystal": build_star_crystal,
    "glow_bud": build_glow_bud,
    "potted_plant": build_potted_plant,
    "glass_frame": build_glass_frame,
}


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    for name in argv or list(BUILDERS):
        BUILDERS[name]()


if __name__ == "__main__":
    main()
