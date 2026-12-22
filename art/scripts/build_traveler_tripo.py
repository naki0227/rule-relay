"""プレイヤー（traveler）を、Tripo で作ったモデルから作る。

    blender -b --factory-startup --python art/scripts/build_traveler_tripo.py

入力は `art/source/tripo/traveler_tripo.glb`（談話室の Tripo のモデル 01a24195-623c-7091-a167-6643103f9c97 を
`tripo_fetch_model` で取り込んだもの。1 つのメッシュ・焼き込みのテクスチャ・骨格なし。docs/ai-usage.md）。
出力は `assets/models/traveler.glb` と `art/source/traveler.blend`。この
スクリプト（Claude Code が書いた加工）は次のことをする:

- 向きと大きさ: 顔を +Y に向け、足もとを原点（Z=0）に置き、背丈を前のモデルと同じ 1.76 m にする（art/README.md の約束）。
- 形を整える（2026-12-22 本人「ポリゴン歪んでる。凸凹に見えてやだ」）: 頭・ファスナー・肩ひもの前・ズボンのすそは、
  元の形を測って均等な面で作り直し（traveler_head.py）、残りの体と荷物は表面をならす（surface.py）。
  デザイン・大きさ・色・動きは元のまま。
- 色替え: 上着とフードの空色の面をマテリアル `Accent` に分ける。テクスチャは明暗だけ（白〜灰）にして、
  ゲーム側（`ArtPalette.tint_player`）が掛ける色で 4 色に変わるようにする。ほかの面は `Tripo`（もとの絵）。
- 骨格と動き: 骨は前のモデルと同じ名前（`b_root` `b_torso` `b_head` `b_arm_l` `b_arm_r` `b_leg_l` `b_leg_r`。rig.py）。
  重みは頂点の位置で骨ごとに付ける（滑らかに混ぜる。腕の重みは胴・頭へ漏らさない。最後に検査する）。
  アクションは rig.py と同じ idle / walk / jump / happy / throw。
- 投げる手: throw の 7 フレーム目（手を離す瞬間。MedalThrow.RELEASE_DELAY）の右手の位置を測って表示する。
  その値を `PlayerAvatar.hand_position()` に入れる。

このモデルは腕を横へ張っているので、腕の振りは世界の Z 軸まわり（骨のローカル Y）、上げ下げは Y 軸まわり
（骨のローカル Z）で付ける（骨の向きは rig.py の説明）。
"""

import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.kdtree import KDTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_assets as base  # noqa: E402
import palette as pal  # noqa: E402
import rig as rigmod  # noqa: E402
import surface  # noqa: E402
import traveler_head  # noqa: E402
from build_cast import group  # noqa: E402

SOURCE = base.ROOT / "art" / "source" / "tripo" / "traveler_tripo.glb"
MODEL_NAME = "traveler"
HEIGHT = 1.76  # 前の traveler（頭の房の先）と同じ背丈（m）
TEXTURE_SIZE = 1024
CHIN_TOP = 0.8  # 肩ひもはこの高さまで（上は頬の橙）
HEAD_PART = 3  # 頂点の種類: 作り直した頭（頭の骨だけに付く）

# 関節の位置（高さ 1.76 m にしたときの座標。Z が上、+Y が正面、+X が右）
HIP_Z = 0.26
NECK_Z = 0.78
SHOULDER = (0.33, 0.12, 0.62)  # 腕は少し前へ張り出している（手の先は y=+0.27 あたり）
LEG = (0.17, 0.0, 0.22)

# 重みの境目（高さ・横の位置）
HEAD_FROM, HEAD_TO = 0.74, 0.84  # フードの下の縁あたりで、胴から頭へ移る
ARM_X_FROM, ARM_X_TO = 0.34, 0.42  # 胴（|x| 0.35 まで）より外の袖と手だけが腕
ARM_Z_FROM, ARM_Z_TO = 0.28, 0.36  # 上着のすそ（腕より低い）は腕にしない
LEG_FROM, LEG_TO = 0.12, 0.20  # この高さより下が足
PACK_X = 0.62  # 荷物と肩ひも（腕を輪のように回っている）は、胴のまま。腕・頭に引かれない
HAND_REST = (0.54, 0.27, 0.46)  # 休みの姿勢の手（右手）の真ん中。手の近くは橙の面でも腕にする
HAND_RADIUS = 0.11
ARM_AXIS_NEAR, ARM_AXIS_FAR = 0.16, 0.24  # 腕の軸からこの距離より遠い面は、腕の重みを弱める

# 空色の面（上着・フード・房）を見分ける色相と彩度、橙（荷物・ひも・靴）の色相
BLUE_HUE = (0.5, 0.68)
ORANGE_HUE = (0.05, 0.15)


def smooth(x, a, b):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def hsv(rgb):
    """rgb（N, 3、0〜1）の色相・彩度・明るさ。"""
    mx = rgb.max(axis=1)
    mn = rgb.min(axis=1)
    span = np.where(mx - mn == 0, 1.0, mx - mn)
    r, g, b = rgb[:, 0], rgb[:, 1], rgb[:, 2]
    hue = np.where(mx == r, ((g - b) / span) % 6, np.where(mx == g, (b - r) / span + 2, (r - g) / span + 4)) / 6
    sat = np.where(mx == 0, 0.0, (mx - mn) / np.where(mx == 0, 1.0, mx))
    return hue, sat, mx


def import_tripo():
    base.reset_scene()
    bpy.ops.import_scene.gltf(filepath=str(SOURCE))
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    assert len(meshes) == 1, "Tripo のモデルはメッシュ 1 つのはず"
    obj = meshes[0]
    obj.name = "Body"
    obj.data.name = "Body"
    obj.parent = None
    return obj


def place(obj):
    """顔を +Y へ（Tripo のモデルは +X を向いている）、足もとを Z=0、背丈を HEIGHT に。胴の真ん中を X=Y=0 に。"""
    co = np.array([v.co[:] for v in obj.data.vertices])
    scale = HEIGHT / (co[:, 2].max() - co[:, 2].min())
    rotate = Matrix.Rotation(np.radians(90.0), 4, "Z")
    pts = np.array([(rotate @ Vector(c))[:] for c in co]) * scale
    low = pts[:, 2].min()
    pts[:, 2] -= low
    # 胴（荷物・腕・頭を除く上着）の前後の真ん中を原点に置く。左右はもとから対称
    trunk = (pts[:, 2] > 0.25) & (pts[:, 2] < 0.7) & (np.abs(pts[:, 0]) < 0.3)
    shift_y = -(pts[trunk, 1].min() + pts[trunk, 1].max()) / 2.0
    shift_x = -(pts[:, 0].min() + pts[:, 0].max()) / 2.0
    # 頂点だけでなく法線も正しく動くよう、オブジェクトの変換にして適用する
    obj.matrix_world = Matrix.Translation((shift_x, shift_y, -low)) @ Matrix.Scale(scale, 4) @ rotate
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)


def face_classes(obj, image):
    """各面の色（テクスチャを面の真ん中で見る）で、空色 0・橙 1・その他 2 に分ける。"""
    me = obj.data
    w, h = image.size
    pixels = np.array(image.pixels[:], dtype=np.float32).reshape(h, w, 4)
    uv = me.uv_layers[0].data
    loops = np.array([l.uv[:] for l in uv])
    classes = np.full(len(me.polygons), 2, dtype=np.int8)
    centers = np.zeros((len(me.polygons), 2))
    for i, poly in enumerate(me.polygons):
        centers[i] = loops[list(poly.loop_indices)].mean(axis=0)
    cols = np.clip((centers[:, 0] * w).astype(int), 0, w - 1)
    rows = np.clip((centers[:, 1] * h).astype(int), 0, h - 1)
    hue, sat, val = hsv(pixels[rows, cols, :3])
    blue = (hue > BLUE_HUE[0]) & (hue < BLUE_HUE[1]) & (sat > 0.35) & (val > 0.12)
    orange = (hue > ORANGE_HUE[0]) & (hue < ORANGE_HUE[1]) & (sat > 0.4)
    classes[orange] = 1
    classes[blue] = 0
    return classes, pixels


def accent_pixels(pixels):
    """空色の布の明暗だけを残した白〜灰の絵。色はゲーム側が掛けるので、明るい所を 1.0 に正規化する。"""
    hue, sat, val = hsv(pixels.reshape(-1, 4)[:, :3])
    is_blue = (hue > BLUE_HUE[0]) & (hue < BLUE_HUE[1]) & (sat > 0.35)
    bright = np.percentile(val[is_blue], 90)
    shade = np.clip(val / bright, 0.55, 1.0).astype(np.float32)
    out = np.ones((pixels.shape[0] * pixels.shape[1], 4), dtype=np.float32)
    out[:, :3] = shade[:, None]
    return out


def textured_material(name, image, roughness, color=None):
    """絵（テクスチャ）を貼ったマテリアル。color があれば絵に掛ける（glTF の baseColorFactor になる）。"""
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    bsdf = nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = 0.0
    tex = nodes.new("ShaderNodeTexImage")
    tex.image = image
    if color is None:
        links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        return mat
    mix = nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    mix.blend_type = "MULTIPLY"
    mix.inputs["Factor"].default_value = 1.0
    mix.inputs["B"].default_value = base.srgb(color)
    links.new(tex.outputs["Color"], mix.inputs["A"])
    links.new(mix.outputs["Result"], bsdf.inputs["Base Color"])
    return mat


def split_materials(obj):
    """上着とフードの空色の面を Accent、ほかを Tripo（もとの絵）にする。返り値は頂点ごとの色の種類（面の多数決）。"""
    me = obj.data
    original = bpy.data.images[0]
    original.scale(TEXTURE_SIZE, TEXTURE_SIZE)
    classes, pixels = face_classes(obj, original)
    original.name = "TripoColor"
    accent_image = bpy.data.images.new("TravelerAccentShade", TEXTURE_SIZE, TEXTURE_SIZE)
    accent_image.pixels.foreach_set(accent_pixels(pixels).ravel())
    for image in (original, accent_image):
        image.pack()
    # 色を付けない場面（持ち物の画面のプレビュー）では 1 人目の色で見える
    accent = textured_material(pal.ACCENT, accent_image, 0.85, pal.PLAYER_COLORS[0])
    tripo = textured_material("Tripo", original, 0.8)
    for old in list(bpy.data.materials):
        if old not in (accent, tripo):
            bpy.data.materials.remove(old)
    me.materials.clear()
    me.materials.append(accent)
    me.materials.append(tripo)
    strip = np.empty(len(me.polygons), dtype=np.int32)
    me.attributes["strip"].data.foreach_get("value", strip)
    me.attributes.remove(me.attributes["strip"])
    classes[strip == 1] = 0
    cloth = bright_cloth()
    # 上着の面はどれも同じ明るさの布にする（元の絵の汚れや、作り直した頭との色の段差を出さない）
    for index in np.nonzero(classes == 0)[0]:
        for li in me.polygons[index].loop_indices:
            me.uv_layers[0].data[li].uv = cloth
    for poly, cls in zip(me.polygons, classes):
        poly.material_index = 0 if cls == 0 else 1
    votes = np.zeros((len(me.vertices), 3))
    for poly, cls in zip(me.polygons, classes):
        for vi in poly.vertices:
            votes[vi, cls] += 1
    print(f"faces: accent {int((classes == 0).sum())}, other {int((classes != 0).sum())}")
    return votes.argmax(axis=1)


def bright_cloth():
    """上着の明暗の絵で、いちばん明るい（影の付いていない）布の位置。作り直したフードはここを使う。"""
    image = bpy.data.images["TravelerAccentShade"]
    pixels = np.array(image.pixels[:], dtype=np.float32).reshape(TEXTURE_SIZE, TEXTURE_SIZE, 4)[..., 0]
    block = pixels[: TEXTURE_SIZE // 16 * 16, : TEXTURE_SIZE // 16 * 16].reshape(TEXTURE_SIZE // 16, 16, -1, 16)
    low = block.min(axis=(1, 3))  # 16 px 四方がすべて明るい所（縮小した絵でも色が混ざらない）
    row, col = np.unravel_index(low.argmax(), low.shape)
    return ((col * 16 + 8) / TEXTURE_SIZE, (row * 16 + 8) / TEXTURE_SIZE)


def join(body, part):
    """part を body に合わせて 1 つのメッシュにする（頂点は body のうしろに続く）。"""
    bpy.ops.object.select_all(action="DESELECT")
    body.data.uv_layers[0].name = part.data.uv_layers[0].name
    part.select_set(True)
    body.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.join()


def weights(pts, kind):
    """頂点の位置から骨ごとの重みを決める。返り値は {骨の名前: 頂点ごとの重み}（合計 1）。"""
    x, y, z = pts[:, 0], pts[:, 1], pts[:, 2]
    ax = np.abs(x)
    orange = kind == 1
    face = orange & (z > 0.8) & (y > 0.2)  # 橙に見える肌（顔）は荷物にしない
    # 手（橙に近い肌色の面もある）は、橙でも腕。荷物・肩ひもは胴のまま
    mirrored = np.stack([ax, y, z], axis=1)  # 左腕も右腕に折り返して測る
    to_hand = np.linalg.norm(mirrored - np.array(HAND_REST), axis=1)
    hand = 1.0 - smooth(to_hand, HAND_RADIUS, HAND_RADIUS + 0.08)  # 縁はなだらかに（細い引きつれを作らない）
    pack = orange & (ax < PACK_X) & (z > LEG_TO + 0.06) & ~face & (to_hand > HAND_RADIUS + 0.08)
    # 腕の軸（肩から手まで）から遠い面（輪になった肩ひも・たれたひも）は、腕に引かれない
    near_axis = 1.0 - smooth(_axis_distance(mirrored), ARM_AXIS_NEAR, ARM_AXIS_FAR)
    head = np.where(kind == HEAD_PART, 1.0, smooth(z, HEAD_FROM, HEAD_TO) * ~pack)
    arm = smooth(ax, ARM_X_FROM, ARM_X_TO) * smooth(z, ARM_Z_FROM, ARM_Z_TO) * ~pack * near_axis
    arm = np.maximum(arm, hand * 1.0) * (kind != HEAD_PART)
    arm = arm * (1.0 - head)
    leg = (1.0 - smooth(z, LEG_FROM, LEG_TO)) * (1.0 - head) * (1.0 - arm)
    side = smooth(x, -0.05, 0.05)
    torso = 1.0 - head - arm - leg
    return {
        "b_torso": torso,
        "b_head": head,
        "b_arm_l": arm * (x < 0),
        "b_arm_r": arm * (x >= 0),
        "b_leg_l": leg * (1.0 - side),
        "b_leg_r": leg * side,
    }


def _axis_distance(points):
    """右腕の軸（肩から休みの姿勢の手まで）からの距離。"""
    start = np.array(SHOULDER)
    along = np.array(HAND_REST) - start
    t = np.clip(((points - start) @ along) / (along @ along), 0.0, 1.0)
    return np.linalg.norm(points - (start + t[:, None] * along), axis=1)


def check_weights(pts, w):
    """検査: どの頂点も合計 1・負なし。腕の重みが胴（|x| が肩の内側）や頭へ漏れていない。"""
    total = sum(w.values())
    assert np.allclose(total, 1.0, atol=1e-5), "重みの合計が 1 でない"
    assert all((v >= -1e-6).all() for v in w.values()), "負の重み"
    arm = w["b_arm_l"] + w["b_arm_r"]
    inner = np.abs(pts[:, 0]) < ARM_X_FROM
    assert arm[inner].max() == 0.0, "腕の重みが胴へ漏れている"
    assert arm[pts[:, 2] > HEAD_TO].max() == 0.0, "腕の重みが頭へ漏れている"
    assert (w["b_arm_l"][pts[:, 0] >= 0] == 0).all() and (w["b_arm_r"][pts[:, 0] < 0] == 0).all(), "左右の腕が混ざっている"
    print(
        "weights ok: arm vertices %d (L %d / R %d), head %d, leg %d"
        % (
            (arm > 0).sum(),
            (w["b_arm_l"] > 0).sum(),
            (w["b_arm_r"] > 0).sum(),
            (w["b_head"] > 0.5).sum(),
            ((w["b_leg_l"] + w["b_leg_r"]) > 0.5).sum(),
        )
    )


def build_rig(obj, w):
    rig = rigmod.armature("TravelerRig", [
        ("b_root", (0, 0, 0), None, 0.2),
        ("b_torso", (0, 0, HIP_Z), "b_root", 0.4),
        ("b_head", (0, 0, NECK_Z), "b_torso", 0.4),
        ("b_arm_l", (-SHOULDER[0], SHOULDER[1], SHOULDER[2]), "b_torso", 0.1),
        ("b_arm_r", SHOULDER, "b_torso", 0.1),
        ("b_leg_l", (-LEG[0], LEG[1], LEG[2]), "b_root", 0.1),
        ("b_leg_r", LEG, "b_root", 0.1),
    ])
    for bone, values in w.items():
        group_ = obj.vertex_groups.new(name=bone)
        for index in np.nonzero(values > 1e-4)[0]:
            group_.add([int(index)], float(values[index]), "REPLACE")
    modifier = obj.modifiers.new("Armature", "ARMATURE")
    modifier.object = rig
    world = obj.matrix_world.copy()
    obj.parent = rig
    obj.matrix_world = world
    return rig


def add_actions(rig):
    """idle / walk / jump / happy / throw（rig.py と同じ名前・長さ。投げる手を離すのは 7 フレーム目）。"""
    c = rigmod.cycle

    def rot_keys(frames, values, axis=0):
        out = []
        for f, v in c(frames, values):
            r = [0.0, 0.0, 0.0]
            r[axis] = v
            out.append((f, tuple(r), None, None))
        return out

    def up_keys(frames, values):
        return [(f, None, (0.0, v, 0.0), None) for f, v in c(frames, values)]

    # 立ち止まり: 息をする（胴が少し上下し、頭がわずかに傾き、腕がゆれる）
    rigmod.action(rig, "idle", 48, {
        "b_torso": up_keys(48, [0.0, 0.012]),
        "b_head": [(f, (v, 0.0, 0.0), None, None) for f, v in c(48, [0.0, -0.03])],
        "b_arm_l": rot_keys(48, [0.0, -0.06], 2),
        "b_arm_r": rot_keys(48, [0.0, 0.06], 2),
    })
    # 歩き: 脚を前後に振り、腕（横へ張っている）は前後へ逆に振る。1 歩ごとに胴が弾む（16 フレームで 2 歩）
    rigmod.action(rig, "walk", 16, {
        "b_leg_l": rot_keys(16, [0.0, 0.6, 0.0, -0.6]),
        "b_leg_r": rot_keys(16, [0.0, -0.6, 0.0, 0.6]),
        # 骨のローカル Y は鉛直（腕を水平に回す = 前後へ振る）。肩から手までの X が左右で逆なので、
        # 同じ符号のキーは左右で前後が逆になる（左右が交互・それぞれ反対側の脚と同調。check_walk で確かめる）
        "b_arm_l": rot_keys(16, [0.0, 0.5, 0.0, -0.5], 1),
        "b_arm_r": rot_keys(16, [0.0, 0.5, 0.0, -0.5], 1),
        "b_root": up_keys(16, [0.0, 0.04, 0.0, 0.04]),
        "b_head": [(f, (v, 0.0, 0.0), None, None) for f, v in c(16, [0.0, 0.04, 0.0, 0.04])],
    })
    # 空中: 脚を少したたみ、腕を上げる（1 つの姿勢）
    jump_pose = {
        "b_leg_l": (0.45, 0.0, 0.0), "b_leg_r": (-0.2, 0.0, 0.0),
        "b_arm_l": (0.0, 0.3, -1.1), "b_arm_r": (0.0, -0.3, 1.1),
        "b_head": (-0.1, 0.0, 0.0),
    }
    rigmod.action(rig, "jump", 12, {
        b: [(1, r, None, None), (13, r, None, None)] for b, r in jump_pose.items()
    })
    # 投げる（docs/adr/0017）: 右腕を後ろ上へ振りかぶり、前へ振り下ろす。胴は少しひねる。
    # 手を離すのは 7 フレーム目（ゲーム側の MedalThrow.RELEASE_DELAY = 6/24 秒）。14 フレームで休みへ戻る
    rigmod.action(rig, "throw", 14, {
        "b_arm_r": [
            (1, (0.0, 0.0, 0.0), None, None),
            (4, (0.0, -1.0, 1.3), None, None),
            (7, (0.0, 0.1, 1.5), None, None),
            (9, (0.0, 0.9, 0.6), None, None),
            (15, (0.0, 0.0, 0.0), None, None),
        ],
        "b_arm_l": [
            (1, (0.0, 0.0, 0.0), None, None),
            (4, (0.0, 0.3, -0.5), None, None),
            (9, (0.0, -0.3, -0.2), None, None),
            (15, (0.0, 0.0, 0.0), None, None),
        ],
        "b_torso": [
            (1, (0.0, 0.0, 0.0), None, None),
            (4, (-0.08, -0.3, 0.0), None, None),
            (9, (0.14, 0.25, 0.0), None, None),
            (15, (0.0, 0.0, 0.0), None, None),
        ],
        "b_head": [
            (1, (0.0, 0.0, 0.0), None, None),
            (4, (0.0, 0.25, 0.0), None, None),
            (9, (0.05, -0.15, 0.0), None, None),
            (15, (0.0, 0.0, 0.0), None, None),
        ],
    })
    # 喜ぶ: その場で小さく跳ね、両腕を上げて振る
    rigmod.action(rig, "happy", 24, {
        "b_root": up_keys(24, [0.0, 0.16, 0.0, 0.0]),
        "b_arm_l": [(f, (0.0, 0.5, v), None, None) for f, v in c(24, [-1.3, -1.7])],
        "b_arm_r": [(f, (0.0, -0.5, v), None, None) for f, v in c(24, [1.3, 1.7])],
        "b_head": [(f, (0.0, 0.0, v), None, None) for f, v in c(24, [0.12, -0.12])],
        "b_leg_l": rot_keys(24, [0.0, 0.25, 0.0, 0.0]),
        "b_leg_r": rot_keys(24, [0.0, -0.1, 0.0, 0.0]),
    })


def measure_hand(rig, body, w, frame):
    """throw の frame フレーム目の右手の位置（手の先の頂点の真ん中）を、Blender と Godot の座標で返す。"""
    rest = np.array([v.co[:] for v in body.data.vertices])
    arm = w["b_arm_r"]
    shoulder = np.array(SHOULDER)
    reach = np.linalg.norm(rest - shoulder, axis=1)
    candidates = np.nonzero(arm > 0.99)[0]
    far = candidates[reach[candidates] >= np.percentile(reach[candidates], 96)]
    rig.animation_data_create()
    rig.animation_data.action = bpy.data.actions["throw"]
    bpy.context.scene.frame_set(frame)
    evaluated = body.evaluated_get(bpy.context.evaluated_depsgraph_get())
    mesh = evaluated.to_mesh()
    posed = np.array([mesh.vertices[i].co[:] for i in far])
    evaluated.to_mesh_clear()
    rig.animation_data.action = None
    bpy.context.scene.frame_set(1)
    for pose_bone in rig.pose.bones:
        pose_bone.rotation_euler = (0.0, 0.0, 0.0)
        pose_bone.location = (0.0, 0.0, 0.0)
        pose_bone.scale = (1.0, 1.0, 1.0)
    at = posed.mean(axis=0)
    return at, (at[0], at[2], -at[1])


def check_walk(rig, body, w):
    """検査: walk で左右の腕が交互に前後へ振れ、それぞれ反対側の脚と同調する（手・足の先の前後位置 = Y で見る）。"""
    rest = np.array([v.co[:] for v in body.data.vertices])

    def tip(values, side):
        # 腕は肩から最も遠い頂点、脚は最も低い頂点
        idx = np.nonzero(values > 0.99)[0]
        if side == "arm":
            reach = np.linalg.norm(rest[idx] - np.array(SHOULDER), axis=1)
        else:
            reach = -rest[idx, 2]
        return idx[reach >= np.percentile(reach, 96)]

    groups = {name: tip(w[name], "arm" if name.startswith("b_arm") else "leg") for name in ("b_arm_l", "b_arm_r", "b_leg_l", "b_leg_r")}
    rig.animation_data_create()
    rig.animation_data.action = bpy.data.actions["walk"]
    forward = {}
    for frame in (1, 5, 9, 13):
        bpy.context.scene.frame_set(frame)
        mesh_obj = body.evaluated_get(bpy.context.evaluated_depsgraph_get())
        mesh = mesh_obj.to_mesh()
        forward[frame] = {n: float(np.mean([mesh.vertices[i].co.y for i in ids])) for n, ids in groups.items()}
        mesh_obj.to_mesh_clear()
    rig.animation_data.action = None
    bpy.context.scene.frame_set(1)
    for pose_bone in rig.pose.bones:
        pose_bone.rotation_euler = (0.0, 0.0, 0.0)
        pose_bone.location = (0.0, 0.0, 0.0)
    for frame, y in forward.items():
        print("walk frame %d: Y arm L %.3f R %.3f / leg L %.3f R %.3f" % (frame, y["b_arm_l"], y["b_arm_r"], y["b_leg_l"], y["b_leg_r"]))
    for frame in (5, 13):
        y = forward[frame]
        assert (y["b_arm_l"] - y["b_arm_r"]) * (y["b_leg_l"] - y["b_leg_r"]) < 0, "腕が反対側の脚と同調していない（フレーム %d）" % frame
        assert (y["b_arm_l"] - forward[1]["b_arm_l"]) * (y["b_arm_r"] - forward[1]["b_arm_r"]) < 0, "左右の腕が同時に同じ向きへ振れている（フレーム %d）" % frame
    print("walk swing ok")


def soft_part(obj, classes):
    """場所ごとのならし方（surface.refine の melt）。荷物の横（しわが寄っていた）とファスナーの下の布は強くならし、
    肩ひもは元のまま（ならすと、ひもと服の境目が波打つ）。"""
    strap = [
        f.center.copy() for f in obj.data.polygons
        if classes[f.index] == 1 and f.center.y > -0.12 and LEG_TO + 0.06 < f.center.z < CHIN_TOP
    ]
    tree = KDTree(len(strap))
    for index, at in enumerate(strap):
        tree.insert(at, index)
    tree.balance()

    def choose(at):
        if -0.42 < at.y < -0.12:
            return 1.0
        if abs(at.x) < 0.06 and at.y > 0.15 and 0.2 < at.z < 0.76:
            return 1.0
        return 0.0 if tree.find(at)[2] < 0.03 else None

    return choose


def main():
    body = import_tripo()
    place(body)
    classes, _ = face_classes(body, bpy.data.images[0])
    shape = traveler_head.measure(body, classes)
    # ファスナーの帯は布と同じ色にしてならし、上にまっすぐな帯を作り直す
    strip, cloth_faces = traveler_head.zip_faces(body, classes)
    centers = np.array([body.data.polygons[i].center[:] for i in strip])
    line = (*np.polyfit(centers[:, 2], centers[:, 0], 1), centers[:, 2].min() + 0.012)
    body.data.attributes.new("strip", "INT", "FACE").data.foreach_set(
        "value", np.isin(np.arange(len(classes)), cloth_faces).astype(np.int32)
    )
    softness = soft_part(body, classes)
    untouched = body.copy()
    untouched.data = body.data.copy()
    traveler_head.remove_old(body, classes)
    surface.refine(body, edge=0.045, rounds=40, limit=0.014, melt=softness)
    kind = split_materials(body)
    head = traveler_head.build(shape, body.data.materials[0], bright_cloth())
    band = traveler_head.build_zip(body, line, head.data.materials[1])
    cuffs = traveler_head.build_cuffs(untouched, classes, body.data.materials[0], bright_cloth())
    straps = traveler_head.build_straps(untouched, classes, head.data.materials[1])
    bpy.data.meshes.remove(untouched.data)
    for part, part_kind in ((head, HEAD_PART), (band, 2), (cuffs, 0), (straps, 1)):
        kind = np.concatenate([kind, np.full(len(part.data.vertices), part_kind)])
        join(body, part)
    pts = np.array([v.co[:] for v in body.data.vertices])
    print("height %.3f, width %.3f..%.3f, depth %.3f..%.3f" % (pts[:, 2].max(), pts[:, 0].min(), pts[:, 0].max(), pts[:, 1].min(), pts[:, 1].max()))
    w = weights(pts, kind)
    check_weights(pts, w)
    rig = build_rig(body, w)
    add_actions(rig)
    check_walk(rig, body, w)
    for frame in (1, 4, 7, 9):
        blender_at, godot_at = measure_hand(rig, body, w, frame)
        print("throw frame %d: right hand Blender (%.3f, %.3f, %.3f) = Godot Vector3(%.2f, %.2f, %.2f)" % (frame, *blender_at, *godot_at))
    root = group("Traveler", [rig])
    rigmod.save_and_export_rigged(MODEL_NAME, [root, rig, body], image_format="JPEG")


if __name__ == "__main__":
    main()
