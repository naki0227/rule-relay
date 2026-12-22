"""Tripo Studio の GLB をゲームの向き・縮尺にそろえ、色替えと骨格を付ける。
build_cast.py -- bunny lamb / build_assets.py -- block から呼ぶ。
"""
import math

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.kdtree import KDTree

import build_assets as base
import build_cast as cast
import rig
import surface
from build_traveler_tripo import textured_material

NAMES = {"sprout": "creature_sprout", "mole": "creature_mole", "chick": "creature_chick", "bunny": "critter_bunny", "lamb": "critter_lamb", "block": "ability_block"}

# うさぎの耳の付け根の花（形を残す球）
FLOWER = (-0.12, 0.09, 0.66)
FLOWER_RADIUS = 0.08
# 表面の整え方（surface.refine）。うさぎは毛の先がとげのように立っていたので、いちばん強くならす
SURFACE = {
    "bunny": {"edge": 0.026, "rounds": 60, "limit": 0.02, "band": 0.02},
    "lamb": {"edge": 0.028, "rounds": 14, "limit": 0.006},
    "mole": {"edge": 0.026, "rounds": 26, "limit": 0.006},
    "sprout": {"edge": 0.026, "rounds": 40, "limit": 0.02},
    "chick": {"edge": 0.026, "rounds": 26, "limit": 0.006},
}


def fur_of(obj):
    """うさぎの毛の面なら 1（強くならす）を返す関数。目・鼻・マフラー・花は色と場所で除く（形を残す）。"""
    mesh = obj.data
    image = next(n.image for n in obj.active_material.node_tree.nodes if n.type == "TEX_IMAGE")
    width, height = image.size
    pixels = np.empty(width * height * 4, dtype=np.float32)
    image.pixels.foreach_get(pixels)
    pixels = pixels.reshape(height, width, 4)
    uv = mesh.uv_layers.active.data
    fur = np.zeros(len(mesh.vertices), dtype=bool)
    other = np.zeros(len(mesh.vertices), dtype=bool)
    for loop in mesh.loops:
        u, v = uv[loop.index].uv
        r, g, b = pixels[int(v * height) % height, int(u * width) % width, :3]
        pale = min(r, g, b) > 0.42 and r >= g >= b * 0.98
        (fur if pale else other)[loop.vertex_index] = True
    tree = KDTree(len(mesh.vertices))
    for v in mesh.vertices:
        tree.insert(v.co, v.index)
    tree.balance()
    flower = Vector(FLOWER)

    def is_fur(at):
        if (at - flower).length < FLOWER_RADIUS:
            return None
        return 1.0 if all(fur[i] and not other[i] for _, i, _ in tree.find_n(at, 3)) else None

    return is_fur


def tint_faces(obj, kind):
    mesh = obj.data
    image = next(n.image for n in obj.active_material.node_tree.nodes if n.type == "TEX_IMAGE")
    image.name = kind.title() + "Studio"
    image.scale(1024, 1024)
    image.pack()
    pixels = np.empty(1024 * 1024 * 4, dtype=np.float32)
    image.pixels.foreach_get(pixels)
    pixels = pixels.reshape(1024, 1024, 4)
    uv = np.array([loop.uv[:] for loop in mesh.uv_layers.active.data])
    if kind in ("chick", "mole"):
        mesh.materials.clear()
        mesh.materials.append(textured_material("Plumage" if kind == "chick" else "Coat", image, 0.73))
        return
    name = {"sprout": "Fur", "bunny": "Fur", "lamb": "Wool", "block": "Panel"}[kind]
    mesh.materials.clear()
    mesh.materials.append(textured_material("Studio", image, 0.67))
    mesh.materials.append(textured_material(name, image, 0.63))
    # 白いパネルと毛だけを色替えし、鈴やマフラーはそのまま残す。
    faces = np.array([p.loop_indices[:] for p in mesh.polygons])
    coords = np.clip((uv[faces].mean(axis=1) * 1024).astype(int), 0, 1023)
    rgb = pixels[coords[:, 1], coords[:, 0], :3]
    limit = 0.68 if kind == "block" else 0.46
    tint = (rgb.min(1) > limit * rgb.max(1)) & (rgb.min(1) > 0.16)
    assert 0.01 < tint.mean() < 0.99, (kind, tint.mean())
    for p in mesh.polygons:
        p.material_index = int(tint[p.index])


def ramp(x, a, b):
    t = min(1.0, max(0.0, (x - a) / (b - a)))
    return t * t * (3 - 2*t)


def skin(obj, kind, h):
    bunny = kind == "bunny"
    neck = 0.35 if bunny else 0.415
    ear = 0.695 if bunny else 0.64
    specs = [("b_root", (0, 0, 0), None, .09),
             ("b_body", (0, 0, .14*h), "b_root", .14),
             ("b_head", (0, .04*h, neck*h), "b_body", .16),
             ("b_tail", (0, -.15*h, .23*h), "b_body", .06)]
    for side, sign in (("l",-1),("r",1)):
        specs.extend([
            ("b_ear_"+side, (sign*(.10 if bunny else .28)*h, .06*h, ear*h), "b_head", .09),
            ("b_foot_"+side, (sign*.11*h, 0, .13*h), "b_root", .07),
            ("b_arm_"+side, (sign*.17*h, .02*h, .31*h), "b_body", .07)])
    arm = rig.armature(kind.title()+"Rig", specs)
    groups = {b[0]: obj.vertex_groups.new(name=b[0]) for b in specs}
    for v in obj.data.vertices:
        x, y, z = v.co / h
        side = "l" if x < 0 else "r"
        x = abs(x)
        # 座標ベースで縫い目の両側の頂点に同じ重みを付ける。
        head = ramp(z, neck-.04, neck+.06)
        if bunny:
            e = ramp(z, .66, .80) * ramp(x, .01, .07)
        else:
            e = ramp(x, .267, .352) * ramp(z, .48, .60)
        tail = ramp(-y, .14 if bunny else .20, .25 if bunny else .29) * (1-head)
        foot = ramp(z, .175, .063) * ramp(x, .0, .056)
        hand = ramp(x, .15, .245) * ramp(z, .11, .20) * ramp(z, .39, .30)
        weights = {"b_ear_"+side: head*e, "b_head": head*(1-e),
                   "b_tail": tail, "b_foot_"+side: foot, "b_arm_"+side: hand}
        weights["b_body"] = max(0, 1-sum(weights.values()))
        keep = sorted(((w,k) for k,w in weights.items() if w > .001), reverse=True)[:4]
        total = sum(w for w,_ in keep)
        for w,k in keep:
            groups[k].add([v.index], w/total, "REPLACE")
    obj.modifiers.new("Armature", "ARMATURE").object = arm
    obj.parent = arm
    if bunny:
        cast.bunny_actions(arm, .8)
    else:
        lamb_actions(arm)
    root = cast.group(kind.title()+"Root", [arm])
    rig.save_and_export_rigged(NAMES[kind], [root, arm, obj], "JPEG")


def lamb_actions(arm):
    rot, up = cast._keys_rot, cast._keys_up
    rig.action(arm, "look", 56, {
        "b_head": rot(56, [0, .45, .38, 0, -.42, -.32, 0], 1),
        "b_ear_l": rot(56, [0, -.18, .14, 0], 2)})
    rig.action(arm, "hop", 20, {
        "b_root": up(20, [0, 0, .115, .09, 0]),
        "b_head": rot(20, [0, -.09, .12, 0], 0)})
    rig.action(arm, "idle", 64, {
        "b_body": cast._keys_puff(64, [0, .025, 0, .018]),
        "b_head": rot(64, [0, .15, 0, -.19], 1),
        "b_ear_l": rot(64, [0, -.21, 0, .06], 2),
        "b_ear_r": rot(64, [0, .12, 0, -.15], 2)})
    walk = {"b_body": up(20, [0, .028, 0, .028]), "b_head": rot(20, [0, .07, 0, -.07], 2)}
    for side, k in (("l",-1), ("r",1)):
        walk["b_foot_"+side] = rot(20, [0, .52*k, 0, -.52*k], 0)
        walk["b_arm_"+side] = rot(20, [0, -.36*k, 0, .36*k], 0)
    rig.action(arm, "walk", 20, walk)
    rig.action(arm, "happy", 24, {
        "b_root": up(24, [0, .17, .09, 0, 0, 0]),
        "b_head": rot(24, [0, .13, 0, -.13], 2),
        "b_arm_l": rot(24, [0, -.64, -.36, 0], 2),
        "b_arm_r": rot(24, [0, .64, .36, 0], 2),
        "b_tail": rot(24, [.3, -.3], 1)})


def trim_loop(mesh, scale):
    """生成時に芽の横に付いた吊り輪だけを切り、頭頂の開口をふさぐ。"""
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=.0001)
    unwanted = [v for v in bm.verts if v.co.z / scale > .788 and v.co.x / scale > .047 + max(0, v.co.z / scale-.88)*.5]
    assert unwanted
    bmesh.ops.delete(bm, geom=unwanted, context="VERTS")
    rim = [e for e in bm.edges if e.is_boundary]
    new = bmesh.ops.holes_fill(bm, edges=rim, sides=0)["faces"]
    bmesh.ops.triangulate(bm, faces=new)
    bm.to_mesh(mesh)
    bm.free()


def companion_skin(obj, h, kind):
    """草原のひな。翼の付け根、首、両脚を分け、胸の星は胴に残す。"""
    sprout = kind == "sprout"
    mole = kind == "mole"
    limb = "b_arm_" if mole else "b_wing_"
    specs = [("b_root", (0, 0, 0), None, .07),
             ("b_body", (0, 0, .14*h), "b_root", .13),
             ("b_head", (0, 0, .48*h), "b_body", .12),
             ("b_tail", (0, -.18*h, .25*h), "b_body", .05)]
    for side, sign in (("l", -1), ("r", 1)):
        specs.extend([
            (limb+side, (sign*.25*h, 0, (.51 if sprout else .41)*h), "b_body", .09),
            ("b_foot_"+side, (sign*.118*h, 0, .115*h), "b_root", .05)])
    if sprout:
        specs.append(("b_leaf", (0, 0, .77*h), "b_head", .07))
    arm = rig.armature(kind.title()+"Rig", specs)
    groups = {b[0]: obj.vertex_groups.new(name=b[0]) for b in specs}
    for v in obj.data.vertices:
        x, y, z = v.co / h
        side = "l" if x < 0 else "r"
        wing = ramp(abs(x), .256, .32) * ramp(z, .22, .30)
        if sprout:
            wing *= ramp(z, .38, .46)
        if mole:
            wing = ramp(abs(x), .31, .39) * ramp(z,.13,.22) * ramp(z,.49,.4) * ramp(y,-.17,-.09)
        foot = ramp(z, .132, .074)
        tail = ramp(-y, .25, .335) * ramp(z, .54, .38)
        head = ramp(z, .46, .57)
        if mole:
            tail = 0
            head *= ramp(y, -.24, -.12)
        leaf = ramp(z,.76,.81) if sprout else 0
        if leaf:
            groups["b_leaf"].add([v.index], leaf, "REPLACE")
        rest = 1 - wing - foot - leaf
        for bone, weight in ((limb+side, wing), ("b_foot_"+side, foot),
                             ("b_tail", rest*tail), ("b_head", rest*(1-tail)*head),
                             ("b_body", rest*(1-tail)*(1-head))):
            if weight > .00001:
                groups[bone].add([v.index], weight, "REPLACE")
    obj.modifiers.new("Armature", "ARMATURE").object = arm
    obj.parent = arm
    rot, up = cast._keys_rot, cast._keys_up

    def motion(name, frames, flap, keys):
        for side, sign in (("l", -1), ("r", 1)):
            keys[limb+side] = rot(frames, [sign*a*(.57 if mole else 1) for a in flap], 2)
        if sprout:
            keys["b_leaf"] = rot(frames, [0, .26, .06, -.19], 2)
        rig.action(arm, name, frames, keys)

    motion("idle", 72, [-.57, -.49, -.57, -.51], {
        "b_body": cast._keys_puff(72, [0, .028, 0, .016]),
        "b_head": rot(72, [0, .05, 0, -.12, -.12, 0], 2),
        "b_tail": rot(72, [0, -.16, 0, -.08], 0)})
    motion("look", 64, [-.56, -.4, -.51, -.35], {
        "b_head": rot(64, [0, .5, .5, .08, -.42, -.42, -.14, 0], 1),
        "b_body": rot(64, [0, .07, 0, -.07], 2)})
    walk = {"b_body": up(16, [0, .024, 0, .024]),
            "b_head": rot(16, [0, .1, 0, -.1], 2),
            "b_tail": rot(16, [0, -.24, 0, -.24], 0)}
    for side, sign in (("l", -1), ("r", 1)):
        stride = rig.cycle(16, [1, 0, -1, 0])
        lift = rig.cycle(16, [0, .034, 0, 0] if sign == 1 else [0, 0, 0, .034])
        walk["b_foot_"+side] = [(f, None, (0, rise, -.042*sign*step), None)
                                for (f, step), (_, rise) in zip(stride, lift)]
    motion("walk", 16, [-.45, -.17, -.45, -.17], walk)
    # 実際のジャンプの高さは物理側で決まる。脚をたたみ、着地に向けて翼を広げる。
    motion("jump", 18, [-.28, .75, -.32, .68, -.35, .49], {
        "b_head": rot(18, [0, .14, .05, -.08], 0),
        "b_foot_l": rot(18, [0, -.82, -.67, -.2], 0),
        "b_foot_r": rot(18, [0, -.82, -.67, -.2], 0)})
    motion("hop", 18, [-.56, -.64, .49, .22, -.56, -.52], {
        "b_root": up(18, [0, 0, .085, .115, .075, 0]),
        "b_head": rot(18, [0, -.14, .12, 0, -.13, 0], 0)})
    motion("happy", 24, [-.43, .72, -.41, .79, -.48, .5, -.32, -.48], {
        "b_root": up(24, [0, .086, .135, .09, 0, .045, 0, 0]),
        "b_head": rot(24, [0, .18, 0, -.18], 2),
        "b_tail": rot(24, [0, -.35, 0, -.35], 0)})
    root = cast.group(kind.title()+"Root", [arm])
    rig.save_and_export_rigged(NAMES[kind], [root, arm, obj], "JPEG")


def build(kind):
    base.reset_scene()
    bpy.ops.import_scene.gltf(filepath=str(base.SOURCE_DIR / "tripo" / (kind+".glb")))
    obj, = [o for o in bpy.data.objects if o.type == "MESH"]
    obj.data.name = obj.name
    obj.name = "AbilityBlock" if kind == "block" else "Body"
    obj.data.transform(Matrix.Rotation(math.pi/2, 4, "Z") @ obj.matrix_world)
    obj.parent = None
    obj.matrix_world = Matrix.Identity(4)
    pts = np.array([v.co[:] for v in obj.data.vertices])
    origin = (pts.min(0) + pts.max(0)) / 2
    h = {"bunny": .93, "chick": .665, "mole": .68, "sprout": .71}.get(kind, .86)
    if kind == "block":
        scale = .98 / np.ptp(pts, axis=0)
    else:
        origin[2] = pts[:,2].min()
        origin[1] = np.median(pts[pts[:,2] < origin[2]+.06,1])
        scale = h / np.ptp(pts[:,2])
    for v, p in zip(obj.data.vertices, (pts-origin)*scale):
        v.co = p
    if kind == "sprout":
        trim_loop(obj.data, scale)
    obj.data.update()
    if kind != "block":
        melt = None
        if kind == "bunny":
            melt = fur_of(obj)
        elif kind == "sprout":  # 吊り輪を切ったあとに残る、頭のてっぺんの小さなとげ
            def melt(at):
                return 1.0 if 0.72 < at.z / h < 0.79 and math.hypot(at.x, at.y) > 0.022 else None
        surface.refine(obj, **SURFACE[kind], melt=melt)
    tint_faces(obj, kind)
    if kind == "block":
        base.save_and_export(NAMES[kind], [obj])
    elif kind in ("chick", "mole", "sprout"):
        companion_skin(obj, h, kind)
    else:
        skin(obj, kind, h)
