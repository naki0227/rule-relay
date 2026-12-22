"""広場（ハブ）の置物（街灯・柵・鉢植え・ベンチ）を作る。

    blender -b --factory-startup --python art/scripts/build_hub_props.py              # 全部
    blender -b --factory-startup --python art/scripts/build_hub_props.py -- lamp      # 一部（BUILDERS）

方針: 「人が手入れしている場所」に見えることだけを目的に、特定の文化・時代を示す飾りは付けない。
すべて見た目だけで、当たり判定はゲーム側で付ける（付けない物もある）。原点は足もと、正面は +Y。
柵は 1 区画が長さ 2m（X 方向、中心が原点）で、並べてつなぐ。
"""

import math
import sys
from pathlib import Path


from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import craft  # noqa: E402
import palette as pal  # noqa: E402
from palette import rot  # noqa: E402


FLOWERS = ("#f7c6cf", "#fff3df", "#c7b3ea", "#fbe3bd")


def build_lamp():
    """街灯: 石の台、挽き物の木の柱、真ちゅうの枠の角灯、小さな花かご。"""

    def build(kit):
        kit.stones_ring(0.13, 0.07, (0.13, 0.14), 7, pal.STONE)
        kit.turn([(0, 0), (0.1, 0), (0.1, 0.19), (0.075, 0.22), (0, 0.22)], pal.STONE_DEEP, 14)
        post = [(0, 0.18), (0.075, 0.2), (0.055, 0.3), (0.07, 0.36), (0.045, 0.42), (0.042, 1.3), (0.062, 1.36),
                (0.042, 1.42), (0.04, 1.68), (0.085, 1.74), (0, 1.75)]
        kit.turn(post, pal.WOOD_DARK, 14)
        for z in (0.36, 1.36):
            kit.ring(0.066, 0.013, (0, 0, z), pal.BRASS_DEEP, 14, 5)
        kit.turn([(0, 1.74), (0.13, 1.74), (0.14, 1.77), (0.11, 1.79), (0, 1.79)], pal.BRASS_DEEP, 6)
        kit.special(pal.lathe(kit.bm, [(0, 1.79), (0.085, 1.79), (0.115, 2.05), (0, 2.05)], 6), craft.GLOW)
        for k in range(6):
            a = math.tau * k / 6
            c, n = math.cos(a), math.sin(a)
            kit.rod(0.011, (c * 0.093, n * 0.093, 1.78), (c * 0.123, n * 0.123, 2.06), pal.BRASS_DEEP, 5)
        kit.turn([(0, 2.045), (0.17, 2.045), (0.175, 2.07), (0.1, 2.15), (0.05, 2.2), (0, 2.21)], "#5f6f8f", 6)
        kit.ball(0.028, (0, 0, 2.24), pal.HONEY)
        kit.tube([(0, 0, 1.5), (0.1, 0, 1.56), (0.17, 0, 1.52), (0.17, 0, 1.45)], 0.012, pal.BRASS_DEEP, 5)
        kit.turn([(0, 1.24), (0.05, 1.25), (0.09, 1.33), (0.085, 1.35), (0, 1.33)], pal.WOOD, 12, (0.17, 0, 0))
        for _ in range(26):
            a = kit.rng.uniform(0, math.tau)
            r = kit.rng.uniform(0.02, 0.1)
            kit.leaf((0.17 + math.cos(a) * r, math.sin(a) * r, 1.4 - r * 0.5),
                     (math.cos(a), math.sin(a), 0.5), 0.1, kit.rng.choice((pal.LEAF, pal.LEAF_DEEP, pal.LEAF_LIGHT)))
        for k in range(4):
            a = math.tau * k / 4 + 0.4
            kit.flower((0.17 + math.cos(a) * 0.07, math.sin(a) * 0.07, 1.43), 0.05, FLOWERS[k],
                       matrix=rot(35, "X"))

    craft.export_static("hub_lamp", "HubLamp", build, 71)


def build_fence():
    """柵の1区画（長さ 2m）: 丸い頭の杭3本と、手で割ったような横木2本。"""

    def build(kit):
        for x in (-1.0, 0.0, 1.0):
            kit.turn([(0, 0), (0.075, 0), (0.07, 0.56), (0.085, 0.6), (0.08, 0.68), (0.03, 0.74), (0, 0.745)],
                     pal.WOOD_LIGHT, 10, (x, 0, 0), jitter=0.06)
            kit.ring(0.073, 0.012, (x, 0, 0.5), pal.WOOD, 10, 5)
        for z, tilt in ((0.28, 0.8), (0.48, -0.6)):
            kit.box((2.0, 0.05, 0.11), (0, 0.06, z), pal.WOOD, 0.022, 0.06, rot(tilt, "Y"))
        for x in (-1.0, 0.0, 1.0):
            for z in (0.28, 0.48):
                kit.ball(0.014, (x, 0.09, z), pal.BRASS_DEEP, (1, 0.6, 1), 0, (6, 4))
        for x in (-0.95, 0.12, 0.8):
            for _ in range(7):
                kit.leaf((x + kit.rng.uniform(-0.08, 0.08), kit.rng.uniform(-0.09, 0.12), 0.07),
                         (kit.rng.uniform(-1, 1), kit.rng.uniform(-1, 1), 0.6), 0.16,
                         kit.rng.choice((pal.LEAF, pal.LEAF_LIGHT)))

    craft.export_static("hub_fence", "HubFence", build, 72)


def build_planter():
    """鉢植え: 帯のある素焼きの鉢に、こんもりした葉と花。葉はゲームでそよぐ（マテリアル Leaves）。"""

    def build(kit):
        pot = [(0, 0), (0.18, 0), (0.2, 0.03), (0.255, 0.3), (0.3, 0.31), (0.305, 0.39), (0.27, 0.4), (0.24, 0.34), (0, 0.34)]
        kit.turn(pot, pal.CLAY, 24)
        kit.ring(0.232, 0.014, (0, 0, 0.18), "#e9b596", 24, 5)
        for k in range(10):
            a = math.tau * k / 10
            kit.ball(0.02, (math.cos(a) * 0.24, math.sin(a) * 0.24, 0.235), "#f3dcc6", (1, 1, 1), 0, (6, 4))
        blobs = ((0, 0, 0.56, 0.24), (0.13, 0.08, 0.52, 0.16), (-0.12, -0.06, 0.54, 0.17), (0.02, 0.0, 0.72, 0.15))
        for x, y, z, r in blobs:
            faces = kit.ball(r * 0.9, (x, y, z), "#5f9d50", (1, 1, 0.9), 0, (12, 8), pal.LEAF_LIGHT)
            for f in faces:
                f.material_index = 3
        for i, (x, y, z, r) in enumerate(blobs):
            for k in range(round(r * 200)):
                u = kit.rng.uniform(-0.5, 1)
                a = kit.rng.uniform(0, math.tau)
                d = Vector((math.cos(a) * math.sqrt(1 - u * u), math.sin(a) * math.sqrt(1 - u * u), u))
                kit.leaf(Vector((x, y, z)) + d * r * 0.92, d + Vector((0, 0, 0.4)), 0.13,
                         kit.rng.choice((pal.LEAF, pal.LEAF_LIGHT, "#6aa556")), 0.08, 3)
        for k, (x, y, z) in enumerate(((0.17, 0.17, 0.6), (-0.14, 0.17, 0.6), (0.02, 0.17, 0.74), (-0.08, -0.22, 0.68),
                                       (0.27, 0.02, 0.6), (-0.27, 0.0, 0.62), (0.0, 0.0, 0.88))):
            d = Vector((x, y, z - 0.5)).normalized()
            faces = kit.flower((x, y, z), 0.075, FLOWERS[k % 3], matrix=d.to_track_quat("Z", "Y").to_matrix().to_4x4())
            for f in faces:
                f.material_index = 3

    def materials():
        return craft.standard_materials() + [craft.paint_material("Leaves")]

    craft.export_static("hub_planter", "HubPlanter", build, 73, materials, 60)


def build_bench():
    """ベンチ: 板 3 枚の座面と 2 枚の背、曲がった脚、葉の刺しゅうの座布団。"""

    def build(kit):
        for k in range(3):
            kit.box((1.5, 0.125, 0.05), (0, -0.09 + 0.135 * k, 0.44), pal.WOOD_LIGHT, 0.018, 0.08)
        for z in (0.64, 0.79):
            kit.box((1.5, 0.045, 0.115), (0, -0.19 - (z - 0.6) * 0.12, z), pal.WOOD_LIGHT, 0.018, 0.08, rot(7, "X"))
        for x in (-0.62, 0.62):
            kit.tube([(x, 0.22, 0.0), (x, 0.17, 0.12), (x, 0.18, 0.4)], [0.045, 0.035, 0.035], pal.WOOD_DARK, 8)
            kit.tube([(x, -0.2, 0.0), (x, -0.14, 0.2), (x, -0.16, 0.44), (x, -0.22, 0.87)],
                     [0.045, 0.036, 0.036, 0.026], pal.WOOD_DARK, 8)
            kit.box((0.06, 0.42, 0.05), (x, 0.0, 0.395), pal.WOOD_DARK, 0.018)
            kit.tube([(x, -0.17, 0.62), (x, 0.08, 0.64), (x, 0.2, 0.58), (x, 0.19, 0.42)], 0.026, pal.WOOD_DARK, 7)
        kit.box((0.4, 0.34, 0.09), (-0.34, 0.03, 0.5), "#a9c9e4", 0.044, 0, None, 3)
        kit.box((0.36, 0.09, 0.3), (-0.34, -0.13, 0.67), "#f3dcc0", 0.044, 0, rot(12, "X"), 3)
        for x, y in ((-0.05, 0), (0.05, 0), (0, 0.05), (0, -0.05)):
            kit.ball(0.03, (-0.34 + x, 0.03 + y, 0.544), pal.CREAM, (1, 1, 0.25), 0, (8, 5))

    craft.export_static("hub_bench", "HubBench", build, 74)


BUILDERS = {
    "lamp": build_lamp,
    "fence": build_fence,
    "planter": build_planter,
    "bench": build_bench,
}


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    for name in argv or list(BUILDERS):
        BUILDERS[name]()


if __name__ == "__main__":
    main()
