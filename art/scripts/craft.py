"""作り込んだモデルのための部品（2026-12-22）。palette.py の丸い形の上に、次の 3 つを足す。

- 色は面ごとに頂点の色（Color Attribute "Col"）で塗る。板・石・瓦を 1 枚ずつ少し違う色にでき、
  マテリアルは "Paint" 1 つで済む（＝描く面の数が減る）。光る所・水だけ別のマテリアルにする。
- すき間・軒下・足もとの陰り（環境遮蔽）を、書き出す前に頂点の色へ焼き込む（shade）。
  実行時の重さは増えず、画質の「低」でも立体に見える。陰りは黒ではなく暖かい茶色へ寄せる。
- 瓦・板・石積み・葉の茂み・断面をつなぐ形（loft）など、くり返し使う作り込みの形。

乱数は Kit ごとの固定シード。色は palette.py の定数から取る。
"""

import colorsys
import math
import random

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

import build_assets as base
import palette as pal
from palette import rot

LAYER = "Col"
PAINT, GLOW, WATER = 0, 1, 2
SHADE_TINT = (0.42, 0.27, 0.24)  # 陰りの色（暖かい茶。黒く濁らせない）


def paint_material(name="Paint", roughness=0.85, metallic=0.0):
    """頂点の色をそのまま使うマテリアル（glTF の COLOR_0 になる）。"""
    mat = base.material(name, "#ffffff", roughness, metallic)
    nodes = mat.node_tree
    attr = nodes.nodes.new("ShaderNodeVertexColor")
    attr.layer_name = LAYER
    nodes.links.new(attr.outputs["Color"], nodes.nodes["Principled BSDF"].inputs["Base Color"])
    return mat


def glow_material(strength=1.5):
    return base.material("Glow", pal.LAMP, 0.4, emission=pal.LAMP, strength=strength)


def water_material():
    return base.material("Water", pal.SKY, 0.12, emission=pal.SKY, strength=0.35)


def standard_materials():
    return [paint_material(), glow_material(), water_material()]


class Kit:
    """1 つのメッシュを組み立てる。足した形をすぐ塗る（色と色むら）。"""

    def __init__(self, seed=1):
        self.bm = bmesh.new()
        self.layer = self.bm.loops.layers.float_color.new(LAYER)
        self.weak = self.bm.faces.layers.int.new("weak_shade")
        self.rng = random.Random(seed)

    # --- 塗る ---

    def paint(self, faces, color, jitter=0.0, top=None):
        """faces を color で塗る。jitter は 1 つの部品としての明るさのばらつき。top は上へ向かう色の移り変わり。"""
        r, g, b, _ = pal.srgb(color)
        if jitter:
            h, light, s = colorsys.rgb_to_hls(r, g, b)
            light = min(max(light * (1 + self.rng.uniform(-jitter, jitter)), 0), 1)
            h = (h + self.rng.uniform(-jitter, jitter) * 0.06) % 1.0
            r, g, b = colorsys.hls_to_rgb(h, light, s)
        lo = Vector((r, g, b))
        faces = [f for f in faces if f.is_valid]
        if top is None:
            for f in faces:
                f.material_index = PAINT
                for loop in f.loops:
                    loop[self.layer] = (*lo, 1)
            return faces
        hi = Vector(pal.srgb(top)[:3])
        zs = [v.co.z for f in faces for v in f.verts]
        z0, span = min(zs), max(max(zs) - min(zs), 1e-5)
        for f in faces:
            f.material_index = PAINT
            for loop in f.loops:
                k = (loop.vert.co.z - z0) / span
                loop[self.layer] = (*lo.lerp(hi, k), 1)
        return faces

    def special(self, faces, index):
        for f in faces:
            f.material_index = index
            for loop in f.loops:
                loop[self.layer] = (1, 1, 1, 1)
        return faces

    def soft(self, faces):
        """陰りを弱くする面（広い壁など。隅の頂点しか無いので、焼き込みが面全体に広がってしまう）。"""
        for f in faces:
            f[self.weak] = 1
        return faces

    def move(self, faces, matrix=None, at=(0, 0, 0)):
        verts = list({v for f in faces for v in f.verts})
        if matrix is not None:
            bmesh.ops.transform(self.bm, matrix=matrix, verts=verts)
        bmesh.ops.translate(self.bm, vec=Vector(at), verts=verts)
        return faces

    # --- 形 ---

    def box(self, size, at, color, radius=0.03, jitter=0.05, matrix=None, segments=1):
        radius = min(radius, min(size) * 0.48)
        return self.paint(
            pal.rounded_box(self.bm, size, at, radius, segments, 0, matrix), color, jitter
        )

    def ball(self, r, at, color, scale=(1, 1, 1), jitter=0.04, segments=(14, 9), top=None):
        return self.paint(pal.ellipsoid(self.bm, r, at, scale, segments), color, jitter, top)

    def rod(self, r, a, b, color, segments=8, jitter=0.04):
        return self.paint(pal.capsule(self.bm, r, a, b, segments), color, jitter)

    def turn(self, profile, color, segments=24, at=(0, 0, 0), matrix=None, jitter=0.0, top=None):
        return self.paint(pal.lathe(self.bm, profile, segments, 0, at, matrix), color, jitter, top)

    def ring(self, major, minor, at, color, segments=24, tube=6, matrix=None, arc=math.tau, jitter=0.03):
        return self.paint(
            pal.torus(self.bm, major, minor, at, segments, tube, 0, matrix, arc), color, jitter
        )

    def plate(self, points, depth, color, at=(0, 0, 0), matrix=None, bevel=0.006, jitter=0.04, z=0.0):
        faces = pal.extrude_outline(self.bm, points, depth, z, 0, bevel, matrix, 1)
        return self.paint(self.move(faces, None, at), color, jitter)

    def loft(self, rings, color, jitter=0.0, top=None, caps=True):
        """断面（同じ数の点の輪）を順につないだ形。靴・手袋のように断面が変わる形に使う。"""
        rows = [[self.bm.verts.new(p) for p in ring] for ring in rings]
        faces = []
        n = len(rows[0])
        for lo, hi in zip(rows, rows[1:]):
            for i in range(n):
                j = (i + 1) % n
                faces.append(self.bm.faces.new((lo[i], lo[j], hi[j], hi[i])))
        if caps:
            faces.append(self.bm.faces.new(list(reversed(rows[0]))))
            faces.append(self.bm.faces.new(rows[-1]))
        bmesh.ops.recalc_face_normals(self.bm, faces=faces)
        return self.paint(faces, color, jitter, top)

    def tube(self, points, radius, color, segments=7, jitter=0.03):
        """折れ線に沿う管（つる・持ち手・水の筋）。radius は数か、点ごとの並び。"""
        pts = [Vector(p) for p in points]
        radii = radius if isinstance(radius, (list, tuple)) else [radius] * len(pts)
        rings = []
        side = None
        for i, p in enumerate(pts):
            d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
            ref = side if side is not None else (Vector((0, 0, 1)) if abs(d.z) < 0.9 else Vector((1, 0, 0)))
            u = (ref - d * ref.dot(d)).normalized()
            side = u
            w = d.cross(u)
            rings.append([p + (u * math.cos(a) + w * math.sin(a)) * radii[i]
                          for a in (math.tau * k / segments for k in range(segments))])
        return self.loft(rings, color, jitter)

    # --- 作り込み ---

    def shingle_slope(self, width, length, matrix, colors, row=0.235, tile=0.25, thick=0.045, sag=0.0):
        """瓦の屋根の片面。局所座標: x が棟の向き、y が軒（0）から棟（length）、z が外。1 枚ずつ重ねる。"""
        rows = max(2, round(length / row))
        step = length / rows
        for r in range(rows):
            count = max(2, round(width / tile))
            w = width / count
            shift = 0.5 * (r % 2)
            for c in range(count + (r % 2)):
                x0 = max(-width / 2, -width / 2 + (c - shift) * w)
                x1 = min(width / 2, -width / 2 + (c + 1 - shift) * w)
                if x1 - x0 < 0.05:
                    continue
                half = (x1 - x0) / 2 - 0.006
                long = step * 1.35
                arc = min(half * 0.75, long * 0.5)
                outline = [(half, long), (-half, long)]
                outline += [(-half * math.cos(a), arc - arc * math.sin(a))
                            for a in (math.pi * k / 4 for k in range(5))]
                lift = self.rng.uniform(0.0, 0.008)
                tilt = rot(math.degrees(math.atan2(thick * 0.95, step)), "X")
                x = (x0 + x1) / 2
                dip = -sag * (1 - (2 * x / width) ** 2)
                place = matrix @ (Matrix.Translation((x, r * step - step * 0.18, thick * 0.9 + lift + dip))
                                  @ tilt.inverted())
                self.paint(self._tile(outline, thick, place), self.rng.choice(colors), 0.07)

    def _tile(self, outline, thick, place):
        """瓦 1 枚: 上の面・丸めた縁・側面（重なって見えない裏は作らない）。"""
        cx = sum(p[0] for p in outline) / len(outline)
        cy = sum(p[1] for p in outline) / len(outline)
        def ring(k, z):
            return [self.bm.verts.new(place @ Vector((cx + (x - cx) * k, cy + (y - cy) * k, z)))
                    for x, y in outline]
        inner, edge, low = ring(0.88, thick), ring(1.0, thick * 0.72), ring(1.0, 0.0)
        n = len(outline)
        faces = [self.bm.faces.new(inner)]
        for a, b in ((edge, inner), (low, edge)):
            faces += [self.bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i])) for i in range(n)]
        bmesh.ops.recalc_face_normals(self.bm, faces=faces)
        faces[0].normal_update()
        if faces[0].normal.dot(place.to_3x3() @ Vector((0, 0, 1))) < 0:
            bmesh.ops.reverse_faces(self.bm, faces=faces)
        return faces

    def stones_ring(self, radius, z, size, count, color, matrix=None, jitter=0.1, at=(0, 0, 0)):
        """丸く並ぶ角の丸い石。size は (奥行き, 高さ)。"""
        for k in range(count):
            a = math.tau * k / count
            w = math.tau * radius / count - 0.012
            m = rot(math.degrees(a), "Z") @ rot(self.rng.uniform(-2, 2), "X")
            h = size[1] * self.rng.uniform(0.94, 1.06)
            pos = Vector((math.cos(a) * radius, math.sin(a) * radius, z)) + Vector(at)
            self.box((size[0], w, h), pos, color, 0.04, jitter, m)

    def stone_course(self, a, b, z, size, color, jitter=0.1):
        """a から b（平面の点）へ並ぶ土台の石。長さはばらつかせる。"""
        a, b = Vector(a), Vector(b)
        total = (b - a).length
        angle = math.degrees(math.atan2((b - a).y, (b - a).x))
        t = 0.0
        while t < total - 0.02:
            w = min(self.rng.uniform(0.2, 0.36), total - t)
            if total - t - w < 0.12:
                w = total - t
            p = a.lerp(b, (t + w / 2) / total)
            self.box((w - 0.012, size[0] * self.rng.uniform(0.9, 1.1), size[1]),
                     (p.x, p.y, z), color, 0.045, jitter, rot(angle, "Z"))
            t += w

    def leaf(self, at, normal, size, color, jitter=0.1, material=None):
        """葉 1 枚（まん中で折れた 4 枚の三角）。"""
        n = Vector(normal).normalized()
        q = n.to_track_quat("Z", "Y").to_matrix().to_4x4() @ rot(self.rng.uniform(0, 360), "Z")
        q = q @ rot(self.rng.uniform(-28, 28), "X")
        pts = [(0, -0.5, 0), (0.3, 0.0, 0.05), (0, 0.55, -0.06), (-0.3, 0.0, 0.05)]
        m = Matrix.Translation(Vector(at)) @ q
        v = [self.bm.verts.new(m @ (Vector(p) * size)) for p in pts]
        mid = self.bm.verts.new(m @ Vector((0, 0.05, -0.02 * size)))
        faces = [self.bm.faces.new((v[i], v[(i + 1) % 4], mid)) for i in range(4)]
        self.paint(faces, color, jitter)
        if material is not None:
            for f in faces:
                f.material_index = material
        return faces

    def flower(self, at, r, color, center=pal.HONEY, petals=5, matrix=None):
        """5 枚の花びらの花（上向き。matrix で向きを変える）。"""
        faces = []
        for k in range(petals):
            a = math.tau * k / petals
            faces += self.ball(r * 0.42, (math.cos(a) * r * 0.55, math.sin(a) * r * 0.55, 0), color,
                               (1, 1, 0.45), 0.05, (8, 5))
        faces += self.ball(r * 0.3, (0, 0, r * 0.1), center, (1, 1, 0.7), 0, (8, 5))
        return self.move(faces, matrix, at)

    # --- 仕上げ ---

    def shade(self, distance=0.45, strength=0.75, rays=28, ground=True):
        """すき間と足もとの陰りを頂点の色に焼き込む。"""
        self.bm.normal_update()
        self.bm.faces.ensure_lookup_table()
        tree = BVHTree.FromBMesh(self.bm)
        rng = random.Random(5)
        dirs = []
        for i in range(rays):  # 半球に均等（らせん）
            z = (i + 0.5) / rays
            a = i * 2.399963 + rng.random() * 0.2
            s = math.sqrt(1 - z * z)
            dirs.append((Vector((math.cos(a) * s, math.sin(a) * s, z)), z))
        total = sum(w for _, w in dirs)
        cache = {}
        for f in self.bm.faces:
            if f.material_index != PAINT and f.material_index < 3:
                continue
            for loop in f.loops:
                n = f.normal.lerp(loop.vert.normal, 0.5)
                if n.length < 1e-6:
                    continue
                n.normalize()
                key = (loop.vert.index, round(n.x, 1), round(n.y, 1), round(n.z, 1))
                if key not in cache:
                    q = n.to_track_quat("Z", "Y").to_matrix()
                    p = loop.vert.co + n * 0.012
                    hit = 0.0
                    for d, w in dirs:
                        world = q @ d
                        found = tree.ray_cast(p, world, distance)
                        dist = found[3]
                        if ground and world.z < -1e-4 and p.z / -world.z < (dist or distance):
                            dist = max(p.z, 0) / -world.z
                        if dist is not None:
                            hit += w * (1 - dist / distance)
                    cache[key] = hit / total
                k = min(cache[key] * 1.5, 1.0) * strength * (0.4 if f[self.weak] else 1.0)
                c = loop[self.layer]
                loop[self.layer] = tuple(c[i] * (1 - k * (1 - SHADE_TINT[i])) for i in range(3)) + (1,)

    def object(self, name, materials, smooth=48, shade=True, **options):
        if shade:
            self.bm.verts.index_update()
            self.shade(**options)
        return base.mesh_object(name, self.bm, materials, smooth_angle=smooth)


def root_of(name, children):
    root = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(root)
    for obj in children:
        obj.parent = root
    return root


def export_static(file_name, root_name, build, seed=1, materials=None, smooth=48, **shade):
    """1 つのメッシュのモデルを作って書き出す。build(kit) で形を足す。"""
    base.reset_scene()
    mats = materials() if materials else standard_materials()
    kit = Kit(seed)
    build(kit)
    used = sorted({f.material_index for f in kit.bm.faces})
    obj = kit.object(root_name, mats, smooth, **shade)
    # 使っていないマテリアルの枠は残さない（番号を詰める）
    remap = {old: new for new, old in enumerate(used)}
    indices = [remap[p.material_index] for p in obj.data.polygons]
    keep = [mats[i] for i in used]
    obj.data.materials.clear()
    for m in keep:
        obj.data.materials.append(m)
    obj.data.polygons.foreach_set("material_index", indices)
    root = root_of(root_name + "Root", [obj])
    base.save_and_export(file_name, [root, obj])
    print(f"  {file_name}: {sum(len(p.vertices) - 2 for p in obj.data.polygons)} tris, {len(keep)} mats")
