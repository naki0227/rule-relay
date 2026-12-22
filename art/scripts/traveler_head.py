"""主人公の頭（フード・房の玉・顔・目・口・頬）を、元のモデルから測った丸みで作り直す。

元の頭は、フードと顔の境目の三角形が入り組んでいて、ならしても境目がギザギザに残った（surface.py だけでは
足りなかった）。頭は形が単純なので、次のように測って、均等な格子の面に置き換える。大きさ・傾き・色は元のまま:

- フード: 中心から全方向の半径を元の面で測り、なめらかにした曲面。顔の開き口は、正面から見た元の開き口の
  輪郭（左右対称にならしたもの）で、ふちは丸く内へ巻く。あごの下の合わせ目は細い溝にする
- 顔: 元の顔の奥行きに合わせた楕円体。頬は絵（FaceColor）、目と口は形
"""

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

CENTER = np.array((0.0, 0.12, 1.05))  # フードの半径を測る中心
FACE_MIDDLE = np.array((0.0, 1.035))  # 開き口の真ん中（x, z）
CUT_Z = 0.715  # これより上の、荷物でない面を取り除いて置き換える
CHIN_Z = 0.685  # あごの下は、この高さから上を取り除く
LIP = 0.030  # フードのふちの丸み（半径）
COLUMNS = 112
RINGS = 46
TEXTURE = 512
SKIN = (0.984, 0.867, 0.682)
CHEEK = (0.988, 0.655, 0.455)
INK = (0.240, 0.140, 0.125)
STRAP = (0.965, 0.665, 0.235)
FACE_SPAN = 0.50  # 顔の絵 1 枚が覆う幅の半分（m）


def measure(obj, classes):
    """元の頭から、フードの半径・開き口の輪郭・顔の楕円体・玉の位置を測る。classes: 面の色（0 が空色、1 が橙）。"""
    me = obj.data
    points = np.array([v.co[:] for v in me.vertices])
    tree = BVHTree.FromPolygons([v.co.copy() for v in me.vertices], [tuple(p.vertices) for p in me.polygons])
    top = points[points[:, 2] > points[:, 2].max() - 0.15]
    pom = (top.min(axis=0) + top.max(axis=0)) / 2.0
    pom_radius = (top[:, 0].max() - top[:, 0].min()) / 2.0 * 0.88
    pom[2] = points[:, 2].max() - pom_radius

    dirs, radii = [], []
    for d in _sphere(5000):
        hit = tree.ray_cast(Vector(CENTER + d * 2.0), Vector(-d))
        if hit[0] is None or classes[hit[2]] != 0:
            continue
        at = np.array(hit[0][:])
        if at[2] < CUT_Z + 0.01 or np.linalg.norm(at - pom) < pom_radius * 1.25:
            continue
        dirs.append(d)
        radii.append(np.linalg.norm(at - CENTER))

    # フードの先: 玉のすぐ下で、面がいちばん高い所（玉へ続くくびれは除く）
    tip = max(
        (CENTER + d * r for d, r in zip(dirs, radii)), key=lambda q: q[2]
    )
    edge = _opening(tree, classes)
    face = []
    for x in np.linspace(-0.3, 0.3, 41):
        for z in np.linspace(0.83, 1.24, 31):
            hit = tree.ray_cast(Vector((x, 2.0, z)), Vector((0.0, -1.0, 0.0)))
            features = abs(abs(x) - 0.168) < 0.08 and abs(z - 1.05) < 0.08 or (abs(x) < 0.08 and abs(z - 0.99) < 0.04)
            if hit[0] is not None and classes[hit[2]] != 0 and not features:
                face.append(hit[0][:])
    return {
        "dirs": np.array(dirs), "radii": np.array(radii), "edge": edge,
        "face": _ellipsoid(np.array(face)), "tip": tip, "pom": pom, "pom_radius": pom_radius,
    }


def remove_old(obj, classes):
    """作り直す部分の古い面を取り除く。残した面の番号を返す。"""
    import bmesh

    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.faces.ensure_lookup_table()
    gone = []
    for f in bm.faces:
        c = f.calc_center_median()
        cheek = c.z > 0.8 and c.y > 0.2
        if c.z > CUT_Z and (classes[f.index] == 0 or cheek or (classes[f.index] == 2 and c.y > -0.15)):
            gone.append(f)
        elif c.z > CHIN_Z and c.y > 0.3:  # あごの下へ折れ込んでいた古いふち
            gone.append(f)
    bmesh.ops.delete(bm, geom=gone, context="FACES")
    bm.to_mesh(obj.data)
    bm.free()


def build(shape, accent, accent_uv):
    """頭のメッシュを作って返す。accent: 上着と同じ材質、accent_uv: その絵の明るい布の位置。"""
    image = _paint_face()
    face_mat = _material(image)
    verts, faces, mats, uvs = [], [], [], []

    def add(part, material, uv_of):
        base = len(verts)
        pts, quads = part
        verts.extend(pts)
        for q in quads:
            faces.append([base + i for i in q])
            mats.append(material)
            uvs.append([uv_of(pts[i]) for i in q])

    ink = (0.03, 0.03)
    middle, size = shape["face"]
    add(_hood(shape), 0, lambda p: accent_uv)
    pom_from = len(verts)
    add(_ball(shape["pom"], (shape["pom_radius"],) * 3, 32, 20), 0, lambda p: accent_uv)
    pom_to = len(verts)
    add(_ball(middle, size, 64, 40), 1, _face_uv)

    def on_face(x, z):
        k = 1.0 - ((x - middle[0]) / size[0]) ** 2 - ((z - middle[2]) / size[2]) ** 2
        return np.array((x, middle[1] + size[1] * np.sqrt(max(k, 0.0)), z))

    for side in (-1.0, 1.0):
        at = on_face(side * 0.168, 1.050)
        normal = _unit((at - middle) / np.array(size) ** 2)
        add(_ball(at - normal * 0.012, (0.056, 0.058, 0.030), 32, 18, normal), 1, lambda p: ink)
    line = []
    for t in np.linspace(-1.0, 1.0, 33):
        x = 0.048 * t
        z = 0.997 - 0.022 * abs(np.sin(np.pi * t)) ** 0.75
        line.append(on_face(x, z) + np.array((0.0, 0.002, 0.0)))
    add(_tube(line, 0.0085, 10), 1, lambda p: ink)

    mesh = bpy.data.meshes.new("Head")
    mesh.from_pydata([tuple(v) for v in verts], [], faces)
    mesh.materials.append(accent)
    mesh.materials.append(face_mat)
    layer = mesh.uv_layers.new(name="UVMap")
    for poly, m, corner in zip(mesh.polygons, mats, uvs):
        poly.material_index = m
        poly.use_smooth = True
        for li, uv in zip(poly.loop_indices, corner):
            layer.data[li].uv = uv
    head = bpy.data.objects.new("Head", mesh)
    head["pom"] = (pom_from, pom_to)  # 房の玉の頂点（揺れる骨に付ける）
    bpy.context.scene.collection.objects.link(head)
    return head


def zip_faces(obj, classes):
    """上着の前のファスナーの面（体の真ん中の細い帯）。返り値は、白っぽい面の番号と、まわりの布も含めた番号。"""
    found, around = [], []
    for f in obj.data.polygons:
        c = f.center
        if abs(c.x) < 0.075 and c.y > 0.15 and 0.2 < c.z < 0.76:
            around.append(f.index)
            if classes[f.index] == 2:
                found.append(f.index)
    return found, around


def build_cuffs(obj, classes, accent, accent_uv):
    """ズボンのすそ。元の、靴との境目（ギザギザだった）を測り、丸い縁で覆う。obj と classes はならす前のもの。"""
    tree = BVHTree.FromPolygons([v.co.copy() for v in obj.data.vertices], [tuple(p.vertices) for p in obj.data.polygons])
    low = np.array([v.co[:] for v in obj.data.vertices if 0.1 < v.co.z < 0.22])
    points, quads = [], []
    for side in (-1.0, 1.0):
        leg = low[low[:, 0] * side > 0.03]
        middle = (leg.min(axis=0) + leg.max(axis=0)) / 2.0
        angles, heights, reach = [], [], []
        for a in np.linspace(0, 2 * np.pi, 72, endpoint=False):
            d = np.array((np.cos(a), np.sin(a), 0.0))
            for z in np.linspace(0.25, 0.10, 61):
                start = Vector((middle[0], middle[1], z)) + Vector(d) * 0.22
                hit = tree.ray_cast(start, Vector(-d))
                if hit[0] is not None and classes[hit[2]] == 1:
                    angles.append(a)
                    heights.append(z)
                    reach.append(0.22 - hit[3])
                    break
        angles = np.array(angles)

        def waves(a):
            return np.stack([np.ones_like(a), np.cos(a), np.sin(a), np.cos(2 * a), np.sin(2 * a)], axis=1)

        def fit(values):
            values, keep = np.array(values), np.ones(len(angles), dtype=bool)
            for _ in range(4):
                k = np.linalg.lstsq(waves(angles[keep]), values[keep], rcond=None)[0]
                gap = np.abs(waves(angles) @ k - values)
                keep = gap <= max(0.008, np.median(gap) * 2.5)
            return k

        turn = np.linspace(0, 2 * np.pi, 40, endpoint=False)
        z, r = waves(turn) @ fit(heights), waves(turn) @ fit(reach)
        print("  cuff: middle %s, z %.3f..%.3f, r %.3f..%.3f" % (middle.round(3), z.min(), z.max(), r.min(), r.max()))
        base = len(points)
        sides = 10
        for a, height, radius in zip(turn, z, r):
            d = np.array((np.cos(a), np.sin(a), 0.0))
            for s in range(sides):
                t = 2 * np.pi * s / sides
                points.append(
                    np.array((middle[0], middle[1], height + 0.006 + 0.024 * np.sin(t))) + d * (radius + 0.014 * np.cos(t))
                )
        for i in range(len(turn)):
            j = (i + 1) % len(turn)
            for s in range(sides):
                n = (s + 1) % sides
                quads.append((base + i * sides + s, base + j * sides + s, base + j * sides + n, base + i * sides + n))
    mesh = bpy.data.meshes.new("Cuffs")
    mesh.from_pydata([tuple(p) for p in points], [], quads)
    mesh.materials.append(accent)
    layer = mesh.uv_layers.new(name="UVMap")
    for poly in mesh.polygons:
        poly.use_smooth = True
        for li in poly.loop_indices:
            layer.data[li].uv = accent_uv
    part = bpy.data.objects.new("Cuffs", mesh)
    bpy.context.scene.collection.objects.link(part)
    return part


def build_zip(obj, line, face_mat):
    """上着の面に沿う、まっすぐなファスナーを作る。line: 元の帯の真ん中（z → x の 1 次式）と、下の端の高さ。"""
    tree = BVHTree.FromPolygons([v.co.copy() for v in obj.data.vertices], [tuple(p.vertices) for p in obj.data.polygons])
    slope, offset, low = line
    path = []
    for z in np.linspace(low, 0.76, 26):
        x = slope * z + offset
        hit = tree.ray_cast(Vector((x, 2.0, z)), Vector((0.0, -1.0, 0.0)))
        if hit[0] is not None and hit[0].y > 0.15:
            path.append((x, hit[0].y, z))
    path = np.array(path)
    fit = np.polyfit(path[:, 2], path[:, 1], 4)  # 面の細かい揺れを拾わない
    path[:, 1] = np.polyval(fit, path[:, 2]) + 0.001
    points, quads = _tube(path, 0.017, 12, 0.5)
    mesh = bpy.data.meshes.new("Zip")
    mesh.from_pydata([tuple(v) for v in points], [], quads)
    mesh.materials.append(face_mat)
    layer = mesh.uv_layers.new(name="UVMap")
    for poly in mesh.polygons:
        poly.use_smooth = True
        for li in poly.loop_indices:
            layer.data[li].uv = (0.5, 0.96)  # 顔の絵の、肌色だけの所
    part = bpy.data.objects.new("Zip", mesh)
    bpy.context.scene.collection.objects.link(part)
    return part


def build_straps(obj, classes, face_mat):
    """肩ひもの前側。元のひもの真ん中の線と幅を高さごとに測り、丸みのある帯で覆う。obj と classes はならす前のもの。"""
    tree = BVHTree.FromPolygons([v.co.copy() for v in obj.data.vertices], [tuple(p.vertices) for p in obj.data.polygons])
    points, quads = [], []
    for side in (-1.0, 1.0):
        rows = []
        for z in np.linspace(0.47, 0.70, 47):
            across = []
            for x in np.linspace(0.12, 0.36, 97):
                hit = tree.ray_cast(Vector((side * x, 2.0, z)), Vector((0.0, -1.0, 0.0)))
                if hit[0] is not None and classes[hit[2]] == 1 and hit[0].y > 0.1:
                    across.append((x, hit[0].y))
            if len(across) > 8:
                across = np.array(across)
                rows.append((z, np.median(across[:, 0]), np.percentile(across[:, 1], 70), np.ptp(across[:, 0])))
        rows = np.array(rows)
        z = np.linspace(rows[:, 0].min() + 0.015, 0.74, 24)
        inside = np.minimum(z, rows[:, 0].max())
        x = np.polyval(np.polyfit(rows[:, 0], rows[:, 1], 2), inside)
        y = np.polyval(np.polyfit(rows[:, 0], rows[:, 2], 2), inside)
        half = float(np.median(rows[:, 3])) / 2.0
        print("  strap: z %.3f..%.3f, x %.3f..%.3f, half width %.3f" % (rows[0, 0], rows[-1, 0], x.min(), x.max(), half))
        part = _tube(np.stack([side * x, y - 0.012, z], axis=1), half * 1.08, 16, 0.6)
        base = len(points)
        points.extend(part[0])
        quads.extend(tuple(base + i for i in q) for q in part[1])
    mesh = bpy.data.meshes.new("Straps")
    mesh.from_pydata([tuple(v) for v in points], [], quads)
    mesh.materials.append(face_mat)
    layer = mesh.uv_layers.new(name="UVMap")
    for poly in mesh.polygons:
        poly.use_smooth = True
        for li in poly.loop_indices:
            layer.data[li].uv = (80 / TEXTURE, 20 / TEXTURE)
    part = bpy.data.objects.new("Straps", mesh)
    bpy.context.scene.collection.objects.link(part)
    return part


def _hood(shape):
    dirs, radii, edge = shape["dirs"], shape["radii"], shape["edge"]
    # 遠くまで見る平均で穴（顔・荷物のうしろ）を埋めてから、近くの平均でならす
    grid = _sphere(4000)
    wide = _average(grid, dirs, radii, 11.0)
    near = _average(grid, dirs, radii, 4.0, wide)
    near = _average(grid, grid, near, 5.0)

    # 平均で丸くなった先のとがりを戻す（しずく形。元の先の高さまで、なだらかに立ち上げる）
    peak = _unit(shape["tip"] - CENTER)
    lift = np.linalg.norm(shape["tip"] - CENTER) + 0.012 - _average(peak[None, :], grid, near, 3.5)[0]

    def surface(d):
        away = np.degrees(np.arccos(np.clip(d @ peak, -1.0, 1.0)))
        sharp = np.exp(-(np.sqrt(away**2 + 9.0) - 3.0) / 13.0)
        return CENTER + d * (_average(d, grid, near, 3.5) + lift * sharp)[:, None]

    # 列は開き口を一周。あごの下（合わせ目）だけ細かくする
    down = -np.pi / 2.0
    phis = np.linspace(0.05, 2 * np.pi - 0.05, COLUMNS) + down
    phis = np.concatenate([[down - 0.022, down, down + 0.022], phis])
    ring = np.stack([np.cos(phis), np.zeros_like(phis), np.sin(phis)], axis=1)
    reach = edge(phis) + LIP
    # 開き口の輪郭（正面から見た位置）に来る角度を探す
    target = np.stack([FACE_MIDDLE[0] + np.cos(phis) * reach, FACE_MIDDLE[1] + np.sin(phis) * reach], axis=1)
    axis = np.array((0.0, 1.0, 0.0))
    flat = target - CENTER[[0, 2]]
    turn = np.arctan2(flat[:, 1], flat[:, 0])
    ring = np.stack([np.cos(turn), np.zeros_like(turn), np.sin(turn)], axis=1)
    low, high = np.full(len(phis), 0.05), np.full(len(phis), 1.5)
    for _ in range(24):
        mid = (low + high) / 2
        d = axis * np.cos(mid)[:, None] + ring * np.sin(mid)[:, None]
        out = np.linalg.norm((surface(d) - CENTER)[:, [0, 2]], axis=1) > np.linalg.norm(flat, axis=1)
        high = np.where(out, mid, high)
        low = np.where(out, low, mid)
    start = (low + high) / 2

    rows = []
    steps = np.linspace(0.0, 1.0, RINGS) ** 1.08
    for s in steps[:-1]:
        th = start + (np.pi - start) * s
        d = axis * np.cos(th)[:, None] + ring * np.sin(th)[:, None]
        rows.append(surface(d))
    first, second = rows[0], rows[1]
    inward = _unit(first - second)
    along = _unit(np.roll(first, -1, axis=0) - np.roll(first, 1, axis=0))
    normal = _unit(np.cross(along, inward))
    normal *= np.sign((normal * (first - CENTER)).sum(axis=1))[:, None]
    lip = []
    for a in np.linspace(0.0, np.pi, 9)[1:]:
        lip.append(first - normal * LIP + (normal * np.cos(a) + inward * np.sin(a)) * LIP)
    lip.append(lip[-1] - inward * 0.05 - normal * 0.02)
    rows = lip[::-1] + rows
    # 合わせ目の溝
    for k, row in enumerate(rows):
        depth = 0.022 * max(0.0, 1.0 - max(0, k - len(lip)) / 7.0)
        row[1] = row[1] - normal[1] * depth
    points = [p for row in rows for p in row]
    print("  hood: tip %s, lift %.3f m" % (shape["tip"].round(3), lift))
    count = len(phis)
    order = np.argsort(phis)
    quads = []
    for r in range(len(rows) - 1):
        for i in range(count):
            a, b = order[i], order[(i + 1) % count]
            quads.append((r * count + a, r * count + b, (r + 1) * count + b, (r + 1) * count + a))
    points.append(surface(-axis[None, :])[0])
    last = (len(rows) - 1) * count
    for i in range(count):
        quads.append((last + order[i], last + order[(i + 1) % count], len(points) - 1))
    return _outward(points, quads, CENTER, last)


def _outward(points, quads, center, probe):
    """面の表を外へ向ける（1 枚を調べて、全部を同じ向きにそろえる）。"""
    q = next(q for q in quads if min(q) >= probe // 2)
    a, b, c = (np.array(points[i]) for i in q[:3])
    if np.cross(b - a, c - a) @ (a - center) < 0:
        quads = [tuple(reversed(q)) for q in quads]
    return points, quads


def _opening(tree, classes):
    """正面から見た、顔とフードの境目の輪郭。角度 → 半径の関数（左右対称、低い次数だけ残す）。"""
    angles = np.linspace(-np.pi, np.pi, 180, endpoint=False)
    found = []
    for a in angles:
        last = 0.0
        for r in np.linspace(0.12, 0.42, 121):
            x, z = np.cos(a) * r + FACE_MIDDLE[0], np.sin(a) * r + FACE_MIDDLE[1]
            hit = tree.ray_cast(Vector((x, 2.0, z)), Vector((0.0, -1.0, 0.0)))
            if hit[0] is None or classes[hit[2]] == 0:
                break
            last = r
        found.append(last)
    found = np.array(found)
    from_top = angles - np.pi / 2.0
    basis = np.stack([np.cos(k * from_top) for k in range(6)], axis=1)
    keep = np.ones(len(found), dtype=bool)
    for _ in range(4):  # 境目の欠け（外れ値）を除きながら合わせる
        fit = np.linalg.lstsq(basis[keep], found[keep], rcond=None)[0]
        gap = np.abs(basis @ fit - found)
        keep = gap < max(0.012, np.median(gap) * 2.5)
    return lambda phi: np.stack([np.cos(k * (phi - np.pi / 2.0)) for k in range(6)], axis=1) @ fit


def _ellipsoid(points):
    """顔の奥行きに合う楕円体（左右の中心は 0）。幅と高さはフードの中に収まる値に決め、奥行きと中心だけ合わせる。"""
    best = None
    for width in np.linspace(0.36, 0.44, 9):
        for height in np.linspace(0.26, 0.31, 6):
            for mid_z in np.linspace(1.0, 1.08, 9):
                k = 1.0 - (points[:, 0] / width) ** 2 - ((points[:, 2] - mid_z) / height) ** 2
                if k.min() <= 0.02:
                    continue
                basis = np.stack([np.ones(len(k)), np.sqrt(k)], axis=1)
                fit = np.linalg.lstsq(basis, points[:, 1], rcond=None)[0]
                error = np.abs(basis @ fit - points[:, 1]).mean()
                if best is None or error < best[0]:
                    best = (error, np.array((0.0, fit[0], mid_z)), (width, fit[1], height))
    print("  face ellipsoid: error %.4f m, middle %s, size %s" % (best[0], best[1].round(3), np.round(best[2], 3)))
    return best[1], best[2]


def _average(at, dirs, values, degrees, fallback=None):
    """球面の上のガウス平均。fallback があれば、近くに値が無い所をそれで埋める。"""
    sharp = 1.0 / np.radians(degrees) ** 2
    out = np.empty(len(at))
    for i in range(0, len(at), 512):
        w = np.exp((at[i:i + 512] @ dirs.T - 1.0) * sharp)
        total = w.sum(axis=1)
        if fallback is None:
            out[i:i + 512] = (w @ values) / np.maximum(total, 1e-300)
        else:
            full = len(dirs) / (2.0 * sharp)  # 隙間なく並んでいるときの重みの合計（目安）
            hold = 0.15 * full
            out[i:i + 512] = (w @ values + hold * fallback[i:i + 512]) / (total + hold)
    return out


def _sphere(count):
    i = np.arange(count) + 0.5
    z = 1.0 - 2.0 * i / count
    turn = i * np.pi * (3.0 - np.sqrt(5.0))
    r = np.sqrt(1.0 - z * z)
    return np.stack([r * np.cos(turn), r * np.sin(turn), z], axis=1)


def _unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)


def _ball(middle, size, around, high, normal=None):
    """楕円体。normal を渡すと、3 つめの半径の向きを normal に合わせる（平たい目）。"""
    up = np.array((0.0, 0.0, 1.0))
    if normal is None:
        frame = np.eye(3)
    else:
        side = _unit(np.cross(up, normal))
        frame = np.stack([side, np.cross(normal, side), normal])
    points, quads = [], []
    for r in range(1, high):
        for a in range(around):
            t, p = np.pi * r / high, 2 * np.pi * a / around
            local = np.array((np.sin(t) * np.cos(p), np.sin(t) * np.sin(p), np.cos(t))) * size
            points.append(np.array(middle) + local @ frame)
    for r in range(high - 2):
        for a in range(around):
            b = (a + 1) % around
            quads.append((r * around + a, (r + 1) * around + a, (r + 1) * around + b, r * around + b))
    for sign, row in ((1.0, 0), (-1.0, high - 2)):
        points.append(np.array(middle) + np.array((0.0, 0.0, sign * size[2])) @ frame)
        for a in range(around):
            b = (a + 1) % around
            tri = (len(points) - 1, row * around + a, row * around + b)
            quads.append(tri if sign > 0 else tri[::-1])
    return points, quads


def _tube(line, radius, sides, flat=1.0):
    """線に沿う管。両端は半球。flat で前後の厚みを減らす。"""
    line = np.array(line)
    points, quads = [], []
    tangent = _unit(np.gradient(line, axis=0))
    front = np.array((0.0, 1.0, 0.0))
    for i, (at, t) in enumerate(zip(line, tangent)):
        side = _unit(np.cross(t, front))
        out = np.cross(side, t) * flat
        # 両端は半球ですぼめる
        for s in range(sides):
            a = 2 * np.pi * s / sides
            points.append(at + (side * np.cos(a) + out * np.sin(a)) * radius)
        if i:
            for s in range(sides):
                n = (s + 1) % sides
                quads.append(((i - 1) * sides + s, (i - 1) * sides + n, i * sides + n, i * sides + s))
    for i, sign in ((0, -1.0), (len(line) - 1, 1.0)):
        base = i * sides
        prev = [base + s for s in range(sides)]
        for a in (0.5, 1.0):
            k = np.cos(a * np.pi / 2)
            push = tangent[i] * sign * radius * np.sin(a * np.pi / 2)
            if a == 1.0:
                points.append(line[i] + push)
                new = [len(points) - 1] * sides
            else:
                new = []
                for s in range(sides):
                    points.append(line[i] + (points[base + s] - line[i]) * k + push)
                    new.append(len(points) - 1)
            for s in range(sides):
                n = (s + 1) % sides
                q = [prev[s], prev[n], new[n], new[s]]
                q = q[:3] if a == 1.0 else q
                quads.append(tuple(q) if sign > 0 else tuple(reversed(q)))
            prev = new
    a, b, c = (np.array(points[i]) for i in quads[0][:3])
    if np.cross(b - a, c - a) @ (a - line[0]) < 0:
        quads = [tuple(reversed(q)) for q in quads]
    return points, quads


def _face_uv(p):
    return (0.5 + p[0] / (2 * FACE_SPAN), 0.5 + (p[2] - FACE_MIDDLE[1]) / (2 * FACE_SPAN))


def _paint_face():
    """顔の絵: 肌色と、ふちのやわらかい頬。左下の角は目と口の色。"""
    at = (np.arange(TEXTURE) + 0.5) / TEXTURE
    u, v = np.meshgrid(at, at)
    x = (u - 0.5) * 2 * FACE_SPAN
    z = (v - 0.5) * 2 * FACE_SPAN + FACE_MIDDLE[1]
    color = np.ones((TEXTURE, TEXTURE, 4), dtype=np.float32)
    color[..., :3] = SKIN
    away = np.sqrt(((np.abs(x) - 0.252) / 0.066) ** 2 + ((z - 0.944) / 0.072) ** 2)
    t = np.clip((1.12 - away) / 0.3, 0.0, 1.0)
    t = (t * t * (3 - 2 * t))[..., None]
    color[..., :3] = color[..., :3] * (1 - t) + np.array(CHEEK) * t
    color[:40, :40, :3] = INK
    color[:40, 60:100, :3] = STRAP
    image = bpy.data.images.new("FaceColor", TEXTURE, TEXTURE)
    image.pixels.foreach_set(color.ravel())
    image.pack()
    return image


def _material(image):
    mat = bpy.data.materials.new("Face")
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = 0.7
    tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = image
    mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    return mat
