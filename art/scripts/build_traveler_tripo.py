"""Tripo（3D生成AI）で作ったプレイヤーのモデルを、ゲーム用の骨格付き traveler.glb にする。

    blender -b --factory-startup --python art/scripts/build_traveler_tripo.py                 # 書き出し
    blender -b --factory-startup --python art/scripts/build_traveler_tripo.py -- check build/tv   # 書き出し＋確認用の画像

入力: art/source/tripo/traveler_tripo.glb（談話室の Tripo モデル 01a24195-623c-7091-a167-6643103f9c97 を
tripo_fetch_model で取り込んだもの。1つにつながったメッシュ＋色のテクスチャ 1 枚、骨格なし。docs/ai-usage.md）。

やること（art/README.md の約束に合わせる）:
- 向きと大きさ: 原本は +X を向いているので、正面を +Y にする。高さ 1.7 m（房の先まで。前のモデルは約 1.76 m）、足元を原点、左右は長靴の中央を x=0 に。
- 骨格と動き: 前のモデルと同じ骨の名前（b_root b_torso b_head b_arm_l/r b_leg_l/r）と同じアクション
  （idle walk jump happy throw。build_cast.py の _traveler_rig）。メッシュは 1 つ（名前は Body）なので、
  頂点の位置から骨ごとの重みを付ける（頭・腕・脚の領域。残りは胴）。背中の荷物は胴に付けて、頭や腕に引かれないようにする。
  原本は両腕を真横に広げた T ポーズなので、腕を重みつきで斜め下へ下ろした姿を休みの姿勢にして焼き込む。
- 色替え: テクスチャの空色（上着とフード）の面を別のマテリアル "Accent"（色だけ、ゲームが ArtPalette.tint_player で
  差し替える）に分ける。それ以外（顔・荷物・靴・ひも）は Tripo のテクスチャのまま（マテリアル "TripoTraveler"）。
  "AccentDeep" に当たる部分は無い（上着に別の濃い色が無いので、色替えは Accent だけ）。
"""

import math
import sys
from pathlib import Path

import bpy
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_assets as base  # noqa: E402
import build_cast as cast  # noqa: E402
import palette as pal  # noqa: E402
import rig as rigmod  # noqa: E402

SRC = Path(__file__).resolve().parents[1] / "source" / "tripo" / "traveler_tripo.glb"
HEIGHT = 1.7  # m（房の先まで）
TEXTURE_SIZE = 1024  # 元は 2048。ほぼ平らな色なので半分でも見た目は変わらない

# 関節の位置（m。足元が原点）
JOINTS = {
    "b_torso": (0.0, 0.0, 0.20),
    "b_head": (0.0, 0.0, 0.70),
    "b_arm_l": (-0.27, 0.0, 0.58),
    "b_arm_r": (0.27, 0.0, 0.58),
    "b_leg_l": (-0.15, 0.0, 0.20),
    "b_leg_r": (0.15, 0.0, 0.20),
}
ARM_DROP = math.radians(55)  # T ポーズの腕を下ろす角度


def smooth(a, b, x):
    """a で 0、b で 1 になるなめらかな階段（a > b でも使える）。"""
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def load():
    base.reset_scene()
    bpy.ops.import_scene.gltf(filepath=str(SRC))
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    assert len(meshes) == 1, "Tripo のモデルはメッシュ 1 つのはず"
    return meshes[0]


def vertex_array(mesh):
    co = np.empty(len(mesh.vertices) * 3, dtype=np.float32)
    mesh.vertices.foreach_get("co", co)
    return co.reshape(-1, 3).astype(np.float64)


def orient(obj):
    """+X 向き → +Y 向き、高さ HEIGHT、足元が z=0、長靴の中央が x=y=0。頂点を直接書き換える。"""
    mesh = obj.data
    co = vertex_array(mesh)
    co = np.stack([-co[:, 1], co[:, 0], co[:, 2]], axis=1)  # Z まわり +90°
    co *= HEIGHT / (co[:, 2].max() - co[:, 2].min())
    co[:, 2] -= co[:, 2].min()
    boots = co[co[:, 2] < 0.12]
    co[:, 0] -= (boots[:, 0].min() + boots[:, 0].max()) / 2
    co[:, 1] -= (boots[:, 1].min() + boots[:, 1].max()) / 2
    return co


def loop_colors(mesh):
    """各ループ（面の角）のテクスチャの色 (n, 3)。"""
    img = next(n.image for n in mesh.materials[0].node_tree.nodes if n.type == "TEX_IMAGE")
    w, h = img.size
    pix = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(pix)
    pix = pix.reshape(h, w, 4)
    uv = np.empty(len(mesh.loops) * 2, dtype=np.float32)
    mesh.uv_layers[0].uv.foreach_get("vector", uv)
    uv = uv.reshape(-1, 2)
    px = np.clip((uv[:, 0] * w).astype(int), 0, w - 1)
    py = np.clip((uv[:, 1] * h).astype(int), 0, h - 1)
    return pix[py, px, :3], img


def is_blue(rgb):
    return rgb[..., 2] > rgb[..., 0] + 0.12


def weights(co, vertex_rgb):
    """頂点ごとの骨の重み {骨: (n,)}。領域は m 単位（足元が原点）。"""
    x, y, z = co[:, 0], co[:, 1], co[:, 2]
    leg = (1.0 - smooth(0.17, 0.23, z)) * (np.abs(x) < 0.4)
    head = smooth(0.68, 0.80, z) * (1.0 - leg)
    # 背中の荷物（橙色で、背中側）は頭に引かれない
    pack = (vertex_rgb[:, 0] > vertex_rgb[:, 2] + 0.4) & (y < -0.10) & (z < 0.95)
    head = np.where(pack, 0.0, head)
    arm = (
        smooth(0.27, 0.32, np.abs(x))  # 胴の横幅（約 0.27）の外。帯を狭くして、腕を上げても胴が布のように伸びないようにする
        * smooth(0.30, 0.38, z)
        * (1.0 - smooth(0.66, 0.72, z))
        * smooth(-0.18, -0.10, y)  # 荷物より前
    )
    arm = arm * (1.0 - head) * (1.0 - leg)
    torso = 1.0 - leg - head - arm
    right_leg = smooth(-0.03, 0.03, x)
    right_arm = (x > 0).astype(float)
    return {
        "b_torso": torso,
        "b_head": head,
        "b_arm_l": arm * (1.0 - right_arm),
        "b_arm_r": arm * right_arm,
        "b_leg_l": leg * (1.0 - right_leg),
        "b_leg_r": leg * right_leg,
    }


def lower_arms(co, w):
    """T ポーズの腕を、肩を軸に重みつきで斜め下へ下ろす。"""
    out = co.copy()
    for side, bone in ((-1, "b_arm_l"), (1, "b_arm_r")):
        pivot = np.array(JOINTS[bone])
        rel = co - pivot
        th = side * ARM_DROP
        # Y まわりの回転（x>0 の点は th>0 で下へ）
        rx = rel[:, 0] * math.cos(th) + rel[:, 2] * math.sin(th)
        rz = -rel[:, 0] * math.sin(th) + rel[:, 2] * math.cos(th)
        rotated = np.stack([rx, rel[:, 1], rz], axis=1) + pivot
        out += (rotated - co) * w[bone][:, None]
    return out


def build():
    obj = load()
    mesh = obj.data
    colors, img = loop_colors(mesh)
    loop_vertex = np.empty(len(mesh.loops), dtype=np.int32)
    mesh.loops.foreach_get("vertex_index", loop_vertex)
    n_verts = len(mesh.vertices)
    vertex_rgb = np.zeros((n_verts, 3))
    count = np.zeros(n_verts)
    np.add.at(vertex_rgb, loop_vertex, colors)
    np.add.at(count, loop_vertex, 1.0)
    vertex_rgb /= np.maximum(count, 1.0)[:, None]

    # 面ごとに「空色か」を決める（3 つの角のうち 2 つ以上が空色）
    loop_start = np.empty(len(mesh.polygons), dtype=np.int32)
    loop_total = np.empty(len(mesh.polygons), dtype=np.int32)
    mesh.polygons.foreach_get("loop_start", loop_start)
    mesh.polygons.foreach_get("loop_total", loop_total)
    blue_loop = is_blue(colors).astype(float)
    face_blue = np.array([blue_loop[s : s + t].mean() >= 0.5 for s, t in zip(loop_start, loop_total)])

    co = orient(obj)
    w = weights(co, vertex_rgb)
    co = lower_arms(co, w)
    mesh.vertices.foreach_set("co", co.astype(np.float32).ravel())
    mesh.update()

    # マテリアル: 0 = Accent（色替え用）、1 = Tripo のテクスチャ
    tripo = mesh.materials[0]
    tripo.name = "TripoTraveler"
    bsdf = tripo.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Metallic"].default_value = 0.0
    bsdf.inputs["Roughness"].default_value = 0.8
    img.scale(TEXTURE_SIZE, TEXTURE_SIZE)
    img.pack()
    accent = base.material(pal.ACCENT, pal.PLAYER_COLORS[0], 0.85)
    accent.diffuse_color = base.srgb(pal.PLAYER_COLORS[0])  # ビューポート・確認用の描画の色
    mesh.materials.clear()
    mesh.materials.append(accent)
    mesh.materials.append(tripo)
    mesh.polygons.foreach_set("material_index", np.where(face_blue, 0, 1).astype(np.int32))
    mesh.polygons.foreach_set("use_smooth", np.ones(len(mesh.polygons), dtype=np.bool_))
    print(f"accent faces: {int(face_blue.sum())} / {len(face_blue)}")

    # 骨格と重み
    obj.name = "Body"
    mesh.name = "Body"
    rig = cast._traveler_rig([], JOINTS)
    total = sum(w.values())
    assert np.allclose(total, 1.0), "重みの合計が 1 でない"
    for bone, values in w.items():
        group = obj.vertex_groups.new(name=bone)
        for i in np.nonzero(values > 0.002)[0]:
            group.add([int(i)], float(values[i]), "REPLACE")
    modifier = obj.modifiers.new("Armature", "ARMATURE")
    modifier.object = rig
    obj.parent = rig
    root = cast.group("Traveler", [rig])
    rigmod.save_and_export_rigged("traveler", [root, rig, obj])
    return obj, rig


# --- 確認用の画像 -------------------------------------------------------------------


def render_grid(out_dir, rig, obj):
    """ポーズ × 向きの一覧と、4 色の色替えの一覧を build/ などに書く（Workbench）。"""
    from mathutils import Vector

    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "TEXTURE"
    scene.render.resolution_x = scene.render.resolution_y = 300
    scene.render.film_transparent = False
    cam_data = bpy.data.cameras.new("c")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 2.3
    cam = bpy.data.objects.new("c", cam_data)
    scene.collection.objects.link(cam)
    scene.camera = cam
    out = Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)

    def shot(yaw_deg):
        # yaw 0 = 正面（+Y 側から見る）、90 = 横、180 = 背中側
        d = Vector((math.sin(math.radians(yaw_deg)), math.cos(math.radians(yaw_deg)), 0.25)).normalized()
        cam.location = Vector((0, 0, 0.85)) + d * 5
        cam.rotation_euler = (Vector((0, 0, 0.85)) - cam.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = str(out / "_tmp.png")
        bpy.ops.render.render(write_still=True)
        image = bpy.data.images.load(str(out / "_tmp.png"))
        arr = np.array(image.pixels[:]).reshape(300, 300, 4)
        bpy.data.images.remove(image)
        return arr

    def pose(name, frame):
        act = bpy.data.actions[name]
        rig.animation_data.action = act
        if hasattr(rig.animation_data, "action_slot") and len(act.slots) > 0:
            rig.animation_data.action_slot = act.slots[0]
        scene.frame_set(frame)
        bpy.context.view_layer.update()

    def save(name, rows):
        grid = np.concatenate([np.concatenate(r, axis=1) for r in rows], axis=0)
        h, w, _ = grid.shape
        image = bpy.data.images.new(name, w, h, alpha=True)
        image.pixels = grid.ravel()
        image.filepath_raw = str(out / f"{name}.png")
        image.file_format = "PNG"
        image.save()

    poses = [("idle", 1), ("walk", 5), ("walk", 13), ("jump", 6), ("happy", 7), ("happy", 19), ("throw", 4), ("throw", 8)]
    rows = []
    for yaw in (25, 90, 180):
        row = []
        for name, frame in poses:
            pose(name, frame)
            row.append(shot(yaw))
        rows.append(row)
    save("poses", rows)

    rig.animation_data.action = None
    for pb in rig.pose.bones:
        pb.rotation_euler = (0, 0, 0)
        pb.location = (0, 0, 0)
    bpy.context.view_layer.update()
    accent = bpy.data.materials[pal.ACCENT]
    row = []
    for color in pal.PLAYER_COLORS:
        accent.diffuse_color = base.srgb(color)
        row.append(shot(25))
    save("tints", [row])
    (out / "_tmp.png").unlink()


def measure_hand(rig, obj, action="throw", frame=7):
    """throw の frame フレーム目の右手（右腕の重みが大きい頂点のうち肩から最も遠い点の位置）を測る。
    Blender の座標 (x, y, z) → Godot の (x, z, -y)。player_avatar.gd の hand_position() の値に使う。"""
    act = bpy.data.actions[action]
    rig.animation_data.action = act
    if hasattr(rig.animation_data, "action_slot") and len(act.slots) > 0:
        rig.animation_data.action_slot = act.slots[0]
    bpy.context.scene.frame_set(frame)
    bpy.context.view_layer.update()
    ev = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    mesh = ev.to_mesh()
    co = vertex_array(mesh)
    ev.to_mesh_clear()
    group = obj.vertex_groups["b_arm_r"].index
    wt = np.array([next((g.weight for g in v.groups if g.group == group), 0.0) for v in obj.data.vertices])
    pts = co[wt > 0.5]
    shoulder = np.array(JOINTS["b_arm_r"])
    far = pts[np.argsort(np.linalg.norm(pts - shoulder, axis=1))[-20:]]  # 手の先の 20 点の平均
    hand = far.mean(axis=0)
    print(f"HAND {action}@{frame}: blender=({hand[0]:.3f}, {hand[1]:.3f}, {hand[2]:.3f}) "
          f"godot=({hand[0]:.3f}, {hand[2]:.3f}, {-hand[1]:.3f})")


def main():
    obj, rig = build()
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    measure_hand(rig, obj)
    if argv and argv[0] == "check":
        render_grid(argv[1], rig, obj)


if __name__ == "__main__":
    main()
