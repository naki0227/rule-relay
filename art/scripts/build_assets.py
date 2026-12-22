"""Blender で試作用の3Dモデルを生成し、原本 .blend とゲーム用 .glb を書き出す。

使い方（リポジトリのルートで）:
    blender -b --factory-startup --python art/scripts/build_assets.py
    blender -b --factory-startup --python art/scripts/build_assets.py -- block tree   # 一部だけ

方針:
- 1 Blender 単位 = 1 m = ゲームの1ブロック。Z が上、キャラクターの正面は +Y
  （glTF の Y-up 変換で Godot の前方 -Z になる）。
- 地形・ブロックは中心が原点の 1x1x1。当たり判定はゲーム側の箱で、モデルは見た目だけ。
- 乱数は固定シードで、何度実行しても同じ形になる。
- 世界観は未定のため、特定の設定に寄せない中立的な形・色にしている（仮）。
- プレイヤー・生き物は build_cast.py、目印と拾える物は build_markers.py、広場の置物は
  build_hub_props.py、発射台と鐘は build_contraptions.py。色は palette.py にまとめている。
"""

import math
import random
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[2]
SOURCE_DIR = ROOT / "art" / "source"
EXPORT_DIR = ROOT / "assets" / "models"


# --- 共通 ---------------------------------------------------------------------


def srgb(hex_color):
    """'#rrggbb' を Blender のリニア色 (r, g, b, 1) にする。"""
    hex_color = hex_color.lstrip("#")
    out = []
    for i in range(0, 6, 2):
        c = int(hex_color[i : i + 2], 16) / 255.0
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return (*out, 1.0)


def material(name, color, roughness=0.8, metallic=0.0, emission=None, strength=0.0):
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = srgb(color)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if emission:
        bsdf.inputs["Emission Color"].default_value = srgb(emission)
        bsdf.inputs["Emission Strength"].default_value = strength
    return mat


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mesh_object(name, bm, materials, smooth_angle=None):
    """bmesh からオブジェクトを作る。smooth_angle（度）を指定すると角度で滑らかにする。"""
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for mat in materials:
        mesh.materials.append(mat)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    if smooth_angle is None:
        for poly in mesh.polygons:
            poly.use_smooth = False
    else:
        mesh.shade_smooth()
        mesh.set_sharp_from_angle(angle=math.radians(smooth_angle))
    return obj


def faces_where(bm, predicate):
    return [f for f in bm.faces if predicate(f)]


def set_material(faces, index):
    for f in faces:
        f.material_index = index


def jitter(bm, amount, seed, keep=lambda v: False):
    rng = random.Random(seed)
    for v in bm.verts:
        if keep(v):
            continue
        v.co += Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))) * amount


def add_cube(bm, size, center=(0, 0, 0), material_index=0):
    """bm に直方体を足し、追加した面を返す。"""
    geom = bmesh.ops.create_cube(bm, size=1.0)
    verts = geom["verts"]
    bmesh.ops.scale(bm, vec=Vector(size), verts=verts)
    bmesh.ops.translate(bm, vec=Vector(center), verts=verts)
    faces = list({f for v in verts for f in v.link_faces})
    set_material(faces, material_index)
    return verts, faces


def add_cylinder(bm, radius1, radius2, depth, segments, center, material_index=0, matrix=None):
    geom = bmesh.ops.create_cone(
        bm,
        cap_ends=True,
        cap_tris=False,
        segments=segments,
        radius1=radius1,
        radius2=radius2,
        depth=depth,
        matrix=matrix or Matrix.Identity(4),
    )
    verts = geom["verts"]
    bmesh.ops.translate(bm, vec=Vector(center), verts=verts)
    faces = list({f for v in verts for f in v.link_faces})
    set_material(faces, material_index)
    return verts, faces


def add_sphere(bm, radius, center, scale=(1, 1, 1), subdiv=2, material_index=0, uv=None):
    if uv:
        geom = bmesh.ops.create_uvsphere(bm, u_segments=uv[0], v_segments=uv[1], radius=radius)
    else:
        geom = bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=radius)
    verts = geom["verts"]
    bmesh.ops.scale(bm, vec=Vector(scale), verts=verts)
    bmesh.ops.translate(bm, vec=Vector(center), verts=verts)
    faces = list({f for v in verts for f in v.link_faces})
    set_material(faces, material_index)
    return verts, faces


def bevel_all(bm, offset, segments=2, profile=0.5):
    bmesh.ops.bevel(
        bm,
        geom=list(bm.verts) + list(bm.edges),
        offset=offset,
        segments=segments,
        profile=profile,
        affect="EDGES",
        clamp_overlap=True,
    )


def save_and_export(name, objects):
    SOURCE_DIR.mkdir(parents=True, exist_ok=True)
    EXPORT_DIR.mkdir(parents=True, exist_ok=True)
    # 上書き保存のたびに .blend1（自動バックアップ）を作らない。履歴は Git で持つ
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE_DIR / f"{name}.blend"), compress=True)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=str(EXPORT_DIR / f"{name}.glb"),
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_yup=True,
        export_extras=False,
        export_cameras=False,
        export_lights=False,
    )
    print(f"exported {name}")


# --- 地形 ---------------------------------------------------------------------


def build_grass_cell():
    """草の地面: 土の箱に、縁がギザギザの草の帽子をかぶせる。"""
    reset_scene()
    dirt = material("Dirt", "#b88a5c", 0.95)
    grass = material("Grass", "#84bd5f", 0.85)
    bm = bmesh.new()
    add_cube(bm, (0.985, 0.985, 0.8), (0, 0, -0.1), 0)
    # 草の帽子: 縁の頂点を交互に下げてギザギザにする
    cap = bmesh.new()
    bmesh.ops.create_grid(cap, x_segments=6, y_segments=6, size=0.5)
    bmesh.ops.translate(cap, vec=Vector((0, 0, 0.5)), verts=cap.verts)
    top = list(cap.faces)
    ext = bmesh.ops.extrude_face_region(cap, geom=top)
    side_verts = [e for e in ext["geom"] if isinstance(e, bmesh.types.BMVert)]
    bmesh.ops.translate(cap, vec=Vector((0, 0, -0.16)), verts=side_verts)
    for v in side_verts:
        on_edge = abs(abs(v.co.x) - 0.5) < 1e-4 or abs(abs(v.co.y) - 0.5) < 1e-4
        if not on_edge:
            continue
        step = round((v.co.x + v.co.y + 1.0) / (1.0 / 6.0))
        if step % 2 == 1:
            v.co.z -= 0.07
    bmesh.ops.reverse_faces(cap, faces=top)  # 押し出しで裏返った上面を戻す
    bmesh.ops.recalc_face_normals(cap, faces=cap.faces)
    bmesh.ops.scale(cap, vec=Vector((1.012, 1.012, 1.0)), verts=cap.verts)
    for f in cap.faces:
        f.material_index = 1
    mesh_tmp = bpy.data.meshes.new("tmp")
    cap.to_mesh(mesh_tmp)
    cap.free()
    bm.from_mesh(mesh_tmp)
    bpy.data.meshes.remove(mesh_tmp)
    obj = mesh_object("GrassCell", bm, [dirt, grass])
    save_and_export("grass_cell", [obj])


def build_stone_cell(name, color, seed):
    """岩: 面取りした箱の頂点を少し揺らして、削り出した石らしくする。"""
    reset_scene()
    stone = material("Stone", color, 0.9)
    bm = bmesh.new()
    add_cube(bm, (0.99, 0.99, 0.99))
    bevel_all(bm, 0.11, segments=3)
    jitter(bm, 0.006, seed)
    obj = mesh_object(name, bm, [stone], smooth_angle=50)
    return obj


def build_rock_cell():
    obj = build_stone_cell("RockCell", "#b3a48e", 11)
    save_and_export("rock_cell", [obj])


def build_sandstone_cell():
    obj = build_stone_cell("SandstoneCell", "#e6c995", 23)
    save_and_export("sandstone_cell", [obj])


def build_island_base():
    """浮かぶ島の底: 上面 1x1、下へすぼまる岩の塊（ゲーム側で島の大きさに拡大する）。"""
    reset_scene()
    dirt = material("Dirt", "#a87b52", 0.95)
    stone = material("Stone", "#b9ab92", 0.9)
    bm = bmesh.new()
    rings = [(0.0, 1.0), (-0.15, 0.98), (-0.35, 0.86), (-0.6, 0.62), (-0.82, 0.36), (-1.0, 0.08)]
    rng = random.Random(5)
    loops = []
    segments = 16
    for z, scale in rings:
        loop = []
        for i in range(segments):
            a = math.tau * i / segments
            # 正方形に近い断面（島が四角いので）
            r = scale * 0.5 / max(abs(math.cos(a)), abs(math.sin(a))) ** 0.6
            wobble = 1.0 if z == 0.0 else rng.uniform(0.9, 1.08)
            loop.append(bm.verts.new((math.cos(a) * r * wobble, math.sin(a) * r * wobble, z)))
        loops.append(loop)
    for k in range(len(loops) - 1):
        for i in range(segments):
            a, b = loops[k][i], loops[k][(i + 1) % segments]
            c, d = loops[k + 1][(i + 1) % segments], loops[k + 1][i]
            f = bm.faces.new((a, d, c, b))
            f.material_index = 0 if k < 1 else 1
    bm.faces.new(loops[-1])
    bm.faces.new(list(reversed(loops[0])))  # 上面も閉じて法線を外向きにそろえる（地面に隠れる）
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    obj = mesh_object("IslandBase", bm, [dirt, stone])
    save_and_export("island_base", [obj])


# --- ブロック -----------------------------------------------------------------


def build_ability_block():
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    import studio_cast
    studio_cast.build("block")


def build_procedural_block():
    """能力を受け取るブロック: 面取りした枠と、色を変えられる各面のパネル。
    パネルのマテリアル名 "Panel" をゲーム側で探して、ブロックごとの色に置き換える。"""
    reset_scene()
    frame = material("Frame", "#f6e3bf", 0.75)
    panel = material("Panel", "#ffffff", 0.55)
    rivet = material("Rivet", "#c99a63", 0.6)
    bm = bmesh.new()
    add_cube(bm, (0.98, 0.98, 0.98))
    bevel_all(bm, 0.12, segments=4)
    big = faces_where(bm, lambda f: f.calc_area() > 0.3)
    bmesh.ops.inset_individual(bm, faces=big, thickness=0.11, depth=-0.035, use_even_offset=True)
    set_material(big, 1)
    # パネルの中央に浅い菱形の刻み（向きの手がかりにはしない飾り）
    for f in list(big):
        res = bmesh.ops.inset_individual(bm, faces=[f], thickness=0.2, depth=0.0)
        bmesh.ops.inset_individual(bm, faces=[f], thickness=0.03, depth=-0.012)
        set_material(res["faces"], 1)
    # 四隅の鋲
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1):
                add_sphere(bm, 0.06, (sx * 0.43, sy * 0.43, sz * 0.43), subdiv=2, material_index=2)
    obj = mesh_object("AbilityBlock", bm, [frame, panel, rivet], smooth_angle=35)
    save_and_export("block_procedural", [obj])


# --- 共通の部品（build_cast.py などからも使う） ------------------------------


def _join_as(name, objs, pivot):
    """objs を1つにまとめ、原点を pivot（関節）に置く。"""
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1:
        bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.name = name
    obj.data.name = name
    bpy.context.scene.cursor.location = pivot
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    return obj


# --- 置物 ---------------------------------------------------------------------


def build_tree(name, file_name, seed, height):
    """丸い木: 根の張った幹と枝、葉の塊。塊の表面に葉を重ね、上は明るく下は深い緑。
    葉のマテリアル "Leaves" だけがゲームでそよぐ（src/game/foliage.gd）。"""
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    import craft  # 循環を避けてここで読む（craft はこのファイルの共通の関数を使う）
    import palette as pal

    reset_scene()
    kit = craft.Kit(seed)
    rng = kit.rng
    bark = "#a3795a"
    sway = Vector((rng.uniform(-0.05, 0.05), rng.uniform(-0.05, 0.05), 0))
    trunk = [Vector((0, 0, -0.03)), Vector((0, 0, 0.12)), sway * 0.6 + Vector((0, 0, height * 0.45)),
             sway + Vector((0, 0, height * 0.8)), Vector((0, 0, height + 0.1))]
    kit.tube(trunk, [0.2, 0.135, 0.105, 0.095, 0.07], bark, 10)
    for k in range(5):  # 根
        a = math.tau * k / 5 + rng.uniform(-0.2, 0.2)
        c, n = math.cos(a), math.sin(a)
        kit.tube([(c * 0.07, n * 0.07, 0.16), (c * 0.17, n * 0.17, 0.05), (c * 0.27, n * 0.27, -0.02)],
                 [0.06, 0.05, 0.02], bark, 6)
    for a, z in ((0.6, 0.62), (3.4, 0.72)):  # 枝
        kit.tube([(0, 0, height * z), (math.cos(a) * 0.2, math.sin(a) * 0.2, height * z + 0.16),
                  (math.cos(a) * 0.3, math.sin(a) * 0.3, height * z + 0.36)], [0.055, 0.045, 0.03], bark, 6)
    blobs = [(0.0, 0.0, height + 0.18, 0.56), (0.3, 0.1, height - 0.06, 0.4), (-0.28, -0.16, height + 0.0, 0.42),
             (-0.06, 0.3, height - 0.02, 0.36), (0.1, -0.3, height + 0.02, 0.36), (0.04, -0.03, height + 0.58, 0.38)]
    leaf_index = 3
    low, high = pal.srgb("#5f9d50"), pal.srgb("#b4dd86")
    z0, z1 = height - 0.42, height + 0.98

    def tone(z, spread):
        k = min(max((z - z0) / (z1 - z0) + rng.uniform(-spread, spread), 0), 1)
        return tuple(low[i] + (high[i] - low[i]) * k for i in range(3)) + (1,)

    def color(faces, spread, flat):
        value = tone(sum((v.co.z for f in faces for v in f.verts)) / sum(len(f.verts) for f in faces), spread)
        for f in faces:
            f.material_index = leaf_index
            for loop in f.loops:
                loop[kit.layer] = value if flat else tone(loop.vert.co.z - 0.12, 0)

    centers = [Vector(b[:3]) for b in blobs]
    for x, y, z, r in blobs:
        color(pal.ellipsoid(kit.bm, r * 0.94, (x, y, z), (1, 1, 0.92), (14, 9)), 0, False)
    for i, (x, y, z, r) in enumerate(blobs):
        for k in range(round(r * 150)):  # 球の上に均等に葉を置く。ほかの塊の中になる所は飛ばす
            count = round(r * 150)
            u = 1 - 2 * (k + 0.5) / count
            a = k * 2.399963 + i
            d = Vector((math.cos(a) * math.sqrt(1 - u * u), math.sin(a) * math.sqrt(1 - u * u), u))
            at = centers[i] + Vector((d.x * r, d.y * r, d.z * r * 0.92)) * 0.97
            if any(j != i and (at - centers[j]).length < blobs[j][3] * 0.9 for j in range(len(blobs))):
                continue
            tilt = d + Vector((rng.uniform(-0.35, 0.35), rng.uniform(-0.35, 0.35), rng.uniform(0.0, 0.5)))
            color(kit.leaf(at + d * 0.015, tilt, rng.uniform(0.2, 0.29), "#ffffff", 0, leaf_index), 0.12, True)
    leaves = craft.paint_material("Leaves", 0.85)
    obj = kit.object(name, [craft.paint_material("Bark", 0.9), leaves, leaves, leaves], 60, strength=0.6,
                     distance=0.4)
    # 葉の面はみな、葉むら全体の丸みの向きへ寄せる（1 枚ずつの陰影でちらつかせない）
    mesh = obj.data
    normals = [Vector(n.vector) for n in mesh.corner_normals]
    for poly in mesh.polygons:
        if poly.material_index != leaf_index:
            continue
        for li in poly.loop_indices:
            co = mesh.vertices[mesh.loops[li].vertex_index].co
            near = min(centers, key=lambda c: (co - c).length)
            normals[li] = ((co - near).normalized() * 1.0 + normals[li] * 0.25).normalized()
        poly.material_index = 1
    mesh.normals_split_custom_set(normals)
    while len(mesh.materials) > 2:
        mesh.materials.pop()
    save_and_export(file_name, [obj])
    print(f"  {file_name}: {sum(len(p.vertices) - 2 for p in mesh.polygons)} tris")


def build_props():
    # 小石
    reset_scene()
    stone = material("Stone", "#d6ccbb", 0.85)
    bm = bmesh.new()
    add_sphere(bm, 0.25, (0, 0, 0.1), (1.2, 0.9, 0.6), subdiv=3)
    add_sphere(bm, 0.14, (0.28, 0.12, 0.05), (1, 0.8, 0.6), subdiv=3)
    jitter(bm, 0.012, 3)
    save_and_export("pebbles", [mesh_object("Pebbles", bm, [stone], smooth_angle=60)])

    # 草むら
    reset_scene()
    blade = material("GrassBlade", "#7dbb5a", 0.85)
    blade_light = material("GrassBladeLight", "#a4d47c", 0.85)
    rng = random.Random(7)
    bm = bmesh.new()
    for i in range(9):
        a = rng.uniform(0, math.tau)
        r = rng.uniform(0.0, 0.14)
        h = rng.uniform(0.18, 0.34)
        tilt = Matrix.Rotation(rng.uniform(-0.35, 0.35), 4, "X") @ Matrix.Rotation(a, 4, "Z")
        verts, _ = add_cylinder(bm, 0.03, 0.0, h, 3, (0, 0, 0), i % 2, matrix=tilt)
        bmesh.ops.translate(bm, vec=Vector((math.cos(a) * r, math.sin(a) * r, h / 2)), verts=verts)
    save_and_export("grass_tuft", [mesh_object("GrassTuft", bm, [blade, blade_light])])

    # 花
    reset_scene()
    stem = material("Stem", "#4f8f3c", 0.9)
    petal = material("Petal", "#f7c6cf", 0.6)
    center = material("FlowerCenter", "#f2b84b", 0.6)
    bm = bmesh.new()
    add_cylinder(bm, 0.012, 0.012, 0.22, 5, (0, 0, 0.11), 0)
    for i in range(5):
        a = math.tau * i / 5
        add_sphere(bm, 0.035, (math.cos(a) * 0.04, math.sin(a) * 0.04, 0.23), (1, 1, 0.4), 1, 1)
    add_sphere(bm, 0.025, (0, 0, 0.235), subdiv=1, material_index=2)
    save_and_export("flower", [mesh_object("Flower", bm, [stem, petal, center], smooth_angle=50)])


BUILDERS = {
    "grass": build_grass_cell,
    "rock": build_rock_cell,
    "sandstone": build_sandstone_cell,
    "island": build_island_base,
    "block": build_ability_block,
    "tree": lambda: (
        build_tree("TreeRound", "tree_round", 31, 1.3),
        build_tree("TreeTall", "tree_tall", 47, 1.9),
    ),
    "props": build_props,
}


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    names = argv or list(BUILDERS)
    for name in names:
        BUILDERS[name]()


if __name__ == "__main__":
    main()
