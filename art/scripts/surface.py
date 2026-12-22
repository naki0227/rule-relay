"""生成した形（Tripo）の表面を整える。2026-12-22 本人「主人公とかのポリゴン歪んでる。めっちゃ凸凹に見えてやだ」。

元の GLB は、丸い面を大きさのばらばらな三角形で近似している。輪郭が角ばり、大きい三角形と小さい三角形の
境目で光がむらになり、フードのふちや目のまわりがくぼんで見えた。ここで 3 つのことをする:

1. 絵の継ぎ目で割れている頂点を 1 つにまとめる（割れたままだと継ぎ目で面の向きが食い違い、筋が見える）
2. 長い辺を割り、足した点を平らな面の上ではなく、両端の面の向きから求めた曲面の上に置く（輪郭が丸くなる）
3. 細かいでこぼこだけをならす（Taubin。縮ませない）。辺の角度の重みを使うので、頂点は面に沿ってほとんど
   滑らず、貼ってある絵がずれない。角のある所（目・口・飾り・布のふち）は元の形のまま残し、ゆるい曲面だけを
   強くならす（_softness。全部を同じ強さでならすと、目や口まで溶けた）

面の向き（法線）は、ゆるい曲面では計算し直し、角のある所では元の GLB の値（細かい原型から焼かれた、なめらかな
向き）を使う。ふちまで計算し直すと、粗い三角形の並びがギザギザに見えた。
"""

import bmesh
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree


def refine(obj, edge, rounds=30, limit=0.01, passes=3, band=0.06, crease=(18.0, 42.0), least=0.04, melt=None):
    """obj のメッシュを整える。edge: 辺の長さの上限（m）、rounds: ならす回数、limit: 頂点を動かす上限（m）、
    band: 残す形の細かさ（小さいほど大きなうねりまでならす）、crease: 面の折れ曲がりがこの角度（度）から
    ならす力を弱め始め、終わりの角度で least まで下げる。melt: 場所ごとにならす強さを決める関数
    （点 → 1 で強くならす、0 で元のまま、None でおまかせ）。"""
    mesh = obj.data
    source = _source_normals(mesh)
    if mesh.has_custom_normals:
        mesh.normals_split_custom_set([(0.0, 0.0, 0.0)] * len(mesh.loops))
        mesh.attributes.remove(mesh.attributes["custom_normal"])
    bm = bmesh.new()
    bm.from_mesh(mesh)
    before = len(bm.faces)
    size = max(obj.dimensions) or 1.0
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=size * 1e-5)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges[:], dist=size * 1e-5)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    kept = bm.verts.layers.float.new("softness")
    _softness(bm, kept, crease, least, melt)
    _fair(bm, rounds, limit, band)  # 先にならしてから割る（でこぼこの向きを足した点へ写さない）
    for _ in range(passes):
        if not _split_long_edges(bm, edge):
            break
    _relax_triangles(bm)
    _fair(bm, rounds, limit * 0.5, band)
    bm.normal_update()
    for face in bm.faces:
        face.smooth = True
    for e in bm.edges:
        e.smooth = True
    bm.verts.index_update()
    kept = bm.verts.layers.float["softness"]
    # 同じ 3 点を使う面が重なっていたら 1 枚にする（書き出しで正しくないメッシュになる）
    seen, twice = set(), []
    for face in bm.faces:
        key = frozenset(v.index for v in face.verts)
        if key in seen or len(key) < 3:
            twice.append(face)
        seen.add(key)
    bmesh.ops.delete(bm, geom=twice, context="FACES_ONLY")
    soft = [v[kept] for v in bm.verts]
    bm.verts.layers.float.remove(kept)
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    _set_normals(mesh, soft, source)
    print(f"  surface: {before} -> {len(mesh.polygons)} tris")


def _source_normals(mesh):
    """元のメッシュの面の向きを引く表（いちばん近い三角形と、その 3 つの角の向き）。"""
    mesh.calc_loop_triangles()
    points = [v.co.copy() for v in mesh.vertices]
    tris = [tuple(t.vertices) for t in mesh.loop_triangles]
    corners = [[Vector(mesh.corner_normals[i].vector) for i in t.loops] for t in mesh.loop_triangles]
    return points, tris, corners, BVHTree.FromPolygons(points, tris)


def _set_normals(mesh, soft, source):
    points, tris, corners, tree = source
    result = [None] * len(mesh.loops)
    around = {}
    for poly in mesh.polygons:
        for li in poly.loop_indices:
            around.setdefault(mesh.loops[li].vertex_index, []).append((li, poly))
    for index, fan in around.items():
        own = mesh.vertices[index].normal.copy()
        k = min(max((soft[index] - 0.15) / 0.5, 0.0), 1.0)
        if k >= 1.0:
            for li, _ in fan:
                result[li] = own
            continue
        at = mesh.vertices[index].co
        found = []
        for _, poly in fan:
            # 面の内側へ少し寄せて引く（折れ目の、その面の側の向きを取る）
            near = at.lerp(poly.center, 0.25)
            hit = tree.find_nearest(near)
            a, b, c = (points[i] for i in tris[hit[2]])
            n = _blend_corners(hit[0], (a, b, c), corners[hit[2]])
            found.append(n if n.dot(poly.normal) > 0.0 else poly.normal.copy())
        mean = sum(found, Vector()).normalized()
        together = all(n.dot(mean) > 0.8 for n in found)
        for (li, _), n in zip(fan, found):
            result[li] = (mean if together else n).lerp(own, k).normalized()
    mesh.normals_split_custom_set(result)


def _blend_corners(at, triangle, normals):
    a, b, c = triangle
    area = (b - a).cross(c - a)
    whole = max(area.length_squared, 1e-18)
    wa = (c - b).cross(at - b).dot(area) / whole
    wb = (a - c).cross(at - c).dot(area) / whole
    return (normals[0] * wa + normals[1] * wb + normals[2] * (1.0 - wa - wb)).normalized()


def _softness(bm, kept, crease, least, melt):
    """頂点ごとの、ならしてよい強さ（0〜1）。まわりの辺のいちばんきつい折れ曲がりで決め、となりへなだらかにつなぐ。"""
    low, high = (np.radians(a) for a in crease)
    bm.normal_update()
    raw = {}
    for v in bm.verts:
        bend = max((e.calc_face_angle(0.0) for e in v.link_edges), default=0.0)
        t = min(max((bend - low) / (high - low), 0.0), 1.0)
        raw[v] = 1.0 - (1.0 - least) * t * t * (3.0 - 2.0 * t)
        chosen = melt(v.co) if melt is not None else None
        if chosen is not None:
            raw[v] = float(chosen)
    for _ in range(2):
        near = {v: [e.other_vert(v) for e in v.link_edges] for v in raw}
        raw = {
            v: min(raw[v], 0.5 * raw[v] + 0.5 * sum(raw[n] for n in near[v]) / max(len(near[v]), 1))
            for v in raw
        }
    for v, value in raw.items():
        v[kept] = value


def _split_long_edges(bm, edge):
    kept = bm.verts.layers.float["softness"]
    bm.normal_update()
    long = [e for e in bm.edges if e.calc_length() > edge]
    if not long:
        return False
    normals = {v: v.normal.copy() for v in bm.verts}
    places = {}
    for e in long:
        a, b = e.verts
        middle = (a.co + b.co) / 2
        # 両端の接する面へ下ろした点の真ん中（Phong tessellation）。角（向きが大きく違う所）は平らのまま
        if normals[a].dot(normals[b]) > 0.35:
            onto_a = middle - normals[a] * (middle - a.co).dot(normals[a])
            onto_b = middle - normals[b] * (middle - b.co).dot(normals[b])
            middle = middle.lerp((onto_a + onto_b) / 2, 0.75 * min(a[kept], b[kept]))
        places[frozenset((a, b))] = middle
    made = bmesh.ops.subdivide_edges(bm, edges=long, cuts=1, use_grid_fill=False)
    ends = set(normals)
    for v in (g for g in made["geom_inner"] if isinstance(g, bmesh.types.BMVert)):
        near = [e.other_vert(v) for e in v.link_edges if e.other_vert(v) in ends]
        for i, a in enumerate(near):
            for b in near[i + 1:]:
                at = places.get(frozenset((a, b)))
                if at is not None and ((a.co + b.co) / 2 - v.co).length < 1e-6:
                    v.co = at.copy()
                    break
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
    return True


def _relax_triangles(bm):
    """細長い三角形の組の対角線を入れ替える（絵の継ぎ目・材質の境目・角はそのまま）。"""
    uv = bm.loops.layers.uv.active
    bm.normal_update()
    inner = []
    for e in bm.edges:
        if len(e.link_faces) != 2 or e.calc_face_angle(4.0) > 0.35:
            continue
        a, b = e.link_loops
        joined = (a[uv].uv - b.link_loop_next[uv].uv).length < 1e-5
        joined = joined and (b[uv].uv - a.link_loop_next[uv].uv).length < 1e-5
        if joined:
            inner.append(e)
    bmesh.ops.beautify_fill(bm, faces=list({f for e in inner for f in e.link_faces}), edges=inner)


def _fair(bm, rounds, limit, band):
    """細かいでこぼこをならす。穴の縁と、面が 3 枚以上集まる辺の頂点は動かさない。"""
    bm.verts.index_update()
    kept = bm.verts.layers.float["softness"]
    soft = np.array([v[kept] for v in bm.verts])[:, None]
    count = len(bm.verts)
    start = np.array([v.co[:] for v in bm.verts])
    tris = np.array([[v.index for v in f.verts] for f in bm.faces])
    fixed = np.zeros(count, dtype=bool)
    for e in bm.edges:
        if len(e.link_faces) != 2:
            fixed[[v.index for v in e.verts]] = True
    rows, cols, values = [], [], []
    for k in range(3):
        i, j, o = tris[:, k], tris[:, (k + 1) % 3], tris[:, (k + 2) % 3]
        u, w = start[i] - start[o], start[j] - start[o]
        cross = np.maximum(np.linalg.norm(np.cross(u, w), axis=1), 1e-12)
        cot = np.clip((u * w).sum(axis=1) / cross, 0.05, 6.0)
        rows += [i, j]
        cols += [j, i]
        values += [cot, cot]
    rows, cols, values = map(np.concatenate, (rows, cols, values))
    total = np.maximum(np.bincount(rows, values, count), 1e-9)

    def toward(points):
        mean = np.stack(
            [np.bincount(rows, values * points[cols, k], count) / total for k in range(3)], axis=1
        )
        return mean - points

    points = start.copy()
    shrink = 0.6
    grow = 1.0 / (band - 1.0 / shrink)
    for _ in range(rounds):
        for step in (shrink, grow):
            move = toward(points) * step * soft
            move[fixed] = 0.0
            points = points + move
    moved = points - start
    length = np.linalg.norm(moved, axis=1)
    points = start + moved * np.minimum(1.0, limit * soft[:, 0] / np.maximum(length, 1e-12))[:, None]
    for v, at in zip(bm.verts, points):
        v.co = at
