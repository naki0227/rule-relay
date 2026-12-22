"""動き（アクション）を、体の仕組みから計算して作る。

2026-12-22 本人「モーションもそれぞれの動きにしっかり合わせて」「登る時は登ってほしい」「それぞれの体型に
合わせて理学療法的な観点から骨とか筋肉の動きを決めて」。

キーを数個置いて間を任せる作り方をやめ、1 フレームずつ姿勢を計算する。守ること:

- 支持脚と遊脚: 足は、着いている間は地面と一緒にまっすぐ後ろへ動き、離れたら持ち上がって前へ出る。
  着く時はつま先が上がり（踵から）、離れる時は踵が上がる（つま先で押す）。
- 重心: 体は支える足の上へ少し寄り、傾く。支えの真ん中で膝が曲がるぶん低くなる。
- 頭: 体の傾き・ひねりの逆へ回して水平を保つ（目と耳の平衡を保つはたらき）。頭の重い体ほど大きく効かせる。
- 腕: 反対の脚と一緒に前へ出て、骨盤と肩のひねりを打ち消す。
- 力の順番: 投げる・跳ぶは、脚 → 腰 → 胴 → 肩 → 腕の順に少しずつ遅れて動く。
- 着地: 縮んで受け、少し伸びすぎてから戻る。跳ぶ前にも一度縮む（筋肉は伸ばされた直後がいちばん強い）。
- 揺れもの（耳・芽・房の玉・しっぽ）: 体の上下より遅れて動く。
- 関節の範囲: 腕は肩から先の長さを変えず、休みの姿勢から最大 150 度まで。足首は ±35 度まで。

体型ごとの違いは下の表（SPECIES）と、主人公の関数にまとめた。
"""

import math

import rig as rigmod
from mathutils import Matrix, Vector

TAU = math.tau
# 骨は +Z 向きなので、骨のローカル (x, y, z) は世界の (x, z, -y) にあたる（rig.py の説明）
BONE = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
ANKLE = math.radians(35)
SHOULDER_RANGE = math.radians(150)


# --- 姿勢の部品（どれも世界の向きで考える: +X 右、+Y 前、+Z 上） ---------------------------


def turn(lean=0.0, right=0.0, left=0.0):
    """骨の回転。lean: 前へ倒す、right: 右へ傾ける、left: 左を向く（ラジアン）。"""
    return (-lean, left, -right)


def move(x=0.0, forward=0.0, up=0.0):
    return (x, up, -forward)


def puff(v, wide=0.6):
    """縦に v だけ伸びる（負なら縮む）。体積が変わって見えないよう、横は逆に動かす。"""
    return (1.0 - v * wide, 1.0 + v, 1.0 - v * wide)


def aim(rest, target):
    """rest（休みの姿勢の、関節から手までの向き）を target の向きへ回す。肩の範囲を超えるぶんは止める。"""
    turned = Vector(rest).rotation_difference(Vector(target))
    if turned.angle > SHOULDER_RANGE:
        turned.angle = SHOULDER_RANGE
    return tuple((BONE.inverted() @ turned.to_matrix() @ BONE).to_euler("XYZ"))


def ease(t):
    t = min(1.0, max(0.0, t))
    return t * t * (3.0 - 2.0 * t)


def track(t, *points):
    """(時刻, 値) の点をなめらかにつなぐ。"""
    if t <= points[0][0]:
        return points[0][1]
    for (a, x), (b, y) in zip(points, points[1:]):
        if t <= b:
            return x + (y - x) * ease((t - a) / (b - a))
    return points[-1][1]


def step(phase, stride, lift, duty, height, root=0.0, toe=0.45):
    """片足の骨の (回転, 移動)。phase 0 で着地。height: 足首の骨から地面まで。root: 体ごと浮いた高さ。"""
    p = phase % 1.0
    if p < duty:  # 支持: 地面と一緒に後ろへ。終わりに踵が上がる
        s = p / duty
        forward, up = stride * (0.5 - s), 0.0
        pitch = track(s, (0.0, 0.5 * toe), (0.22, 0.0), (0.62, 0.0), (1.0, -toe))
        up -= root  # 体が浮いても、着いている足は地面から離れない
    else:  # 遊脚: 引き上げてから前へ振り出し、つま先を上げて着地にそなえる
        s = (p - duty) / (1.0 - duty)
        forward = stride * (ease(s) - 0.5)
        up = lift * math.sin(math.pi * s) ** 1.2
        pitch = track(s, (0.0, -toe), (0.45, -0.25 * toe), (1.0, 0.5 * toe))
    pitch = max(-ANKLE, min(ANKLE, pitch))
    # 足首まわりの回転で足の裏がずれるぶんを戻す
    forward -= height * math.sin(pitch)
    up += height * (math.cos(pitch) - 1.0) + abs(math.sin(pitch)) * height * 0.35
    return (pitch, 0.0, 0.0), move(0.0, forward, up)


def sampled(rig, name, frames, pose):
    """pose(t)（t は 0〜1）が返す {骨: (回転, 移動, 拡大)} を、毎フレームのキーにする。"""
    keys = {}
    for frame in range(frames + 1):
        for bone, (rot, loc, scale) in pose(frame / frames).items():
            keys.setdefault(bone, []).append((frame + 1, rot, loc, scale))
    rigmod.action(rig, name, frames, keys)


def wave(t, cycles=1.0, late=0.0):
    return math.sin(TAU * (cycles * t - late))


def bump(t, start, end):
    """start〜end の間だけ放物線で浮く（0〜1）。"""
    s = (t - start) / (end - start)
    return 4.0 * s * (1.0 - s) if 0.0 < s < 1.0 else 0.0


# --- 主人公 -----------------------------------------------------------------------------
# 頭が体の半分あり、脚は短く、大きな荷物を背負う。重心が高く後ろ寄りなので、
# 歩幅は小さく・足は速く、体は常に少し前へ倒して荷物とつり合わせる。頭は大きく揺らさない。


def hero(rig, shoulder, hand, ankle):
    """shoulder / hand: 右肩と休みの姿勢の右手の位置、ankle: 脚の骨の高さ。"""
    rest = Vector(hand) - Vector(shoulder)

    def arms(right, left, shrug_r=0.0, shrug_l=0.0, ahead=0.0):
        """手を肩から見てどちらへ伸ばすか（右腕の向きで書く。左は左右を返す）。shrug: 肩甲骨ごと上がる量、ahead: 前へ出る量。"""
        l_rest = Vector((-rest.x, rest.y, rest.z))
        return {
            "b_arm_r": (aim(rest, right), move(0, ahead, shrug_r), None),
            "b_arm_l": (aim(l_rest, (-left[0], left[1], left[2])), move(0, ahead, shrug_l), None),
        }

    def mix(a, b, k):
        return tuple(x + (y - x) * k for x, y in zip(a, b))

    def pom(t, amp, cycles=1.0, late=0.2):
        return {"b_pom": (turn(lean=amp * wave(t, cycles, late), right=0.5 * amp * wave(t, cycles / 2, late)), None, None)}

    loose = (0.24, 0.10, -0.17)  # 力を抜いた腕（上着の丸みに沿って下がる）

    def idle(t):
        # 1 周 = 呼吸 2 回・体重の移し替え 1 往復。胸が先にふくらみ、肩が少し遅れて上がる
        breath = 0.5 - 0.5 * math.cos(TAU * 2 * t)
        late = 0.5 - 0.5 * math.cos(TAU * (2 * t - 0.12))
        shift = wave(t)
        arm = (loose[0] + 0.012 * late, loose[1], loose[2] + 0.02 * late)
        return {
            "b_torso": (turn(lean=0.03, right=0.022 * shift), move(0.010 * shift, 0, 0.004 * breath), puff(0.014 * breath, -0.7)),
            "b_head": (turn(lean=-0.03 + 0.018 * breath, right=-0.03 * shift, left=0.05 * wave(t, 1, 0.2)), None, None),
            **arms(arm, arm, 0.007 * late, 0.007 * late),
            **pom(t, 0.05, 2),
        }

    def gait(stride, lift, duty, hop, lean, roll, twist, forward, back):
        def pose(t):
            # t = 0 で左足が着く。右足は半周ずれる
            mid = duty / 2.0
            fly = hop * (0.5 - 0.5 * math.cos(TAU * 2 * (t - mid)))
            onto = math.cos(TAU * (t - mid))  # 左足の支えの真ん中で 1（体重は左）
            sink = -0.022 * (0.5 + 0.5 * math.cos(TAU * 2 * (t - mid)))
            swing = math.cos(TAU * t)  # 左足が前で 1 → 右腕が前
            l_rot, l_loc = step(t, stride, lift, duty, ankle, fly)
            r_rot, r_loc = step(t + 0.5, stride, lift, duty, ankle, fly)
            right = mix(back, forward, 0.5 + 0.5 * swing)
            left = mix(back, forward, 0.5 - 0.5 * swing)
            return {
                "b_root": (None, move(0, 0, fly), None),
                "b_leg_l": (l_rot, l_loc, None),
                "b_leg_r": (r_rot, r_loc, None),
                "b_torso": (turn(lean, -roll * onto, twist * swing), move(-0.018 * onto, 0, sink), puff(1.2 * sink)),
                # 頭は傾きとひねりを打ち消し、前を見続ける。重い頭は体の沈みに少し遅れてうなずく
                "b_head": (turn(-0.8 * lean + 0.03 * wave(t, 2, 0.1), 0.85 * roll * onto, -0.9 * twist * swing), None, None),
                **arms(right, left),
                **pom(t, 0.22 if hop > 0.03 else 0.12, 2),
            }

        return pose

    walk = gait(0.22, 0.05, 0.6, 0.0, 0.06, 0.07, 0.10, (0.19, 0.22, -0.10), (0.25, -0.05, -0.17))
    run = gait(0.36, 0.10, 0.36, 0.055, 0.17, 0.05, 0.17, (0.12, 0.27, 0.02), (0.22, -0.20, -0.08))

    def jump(t):
        # 踏み切った瞬間: 足首・膝・股関節が伸びきり、腕を振り上げる → 上りの間に脚をたたむ
        tuck = track(t, (0.0, 0.0), (0.25, 0.1), (1.0, 1.0))
        up = track(t, (0.0, 0.2), (0.35, 1.0), (1.0, 0.75))
        arm = mix((0.24, 0.06, -0.16), (0.21, 0.14, 0.20), up)
        toe = track(t, (0.0, -0.6), (0.4, -0.45), (1.0, -0.1))
        return {
            "b_torso": (turn(lean=track(t, (0, 0.10), (1, 0.04))), None, puff(track(t, (0, 0.03), (0.2, 0.07), (1, 0.0)))),
            "b_head": (turn(lean=track(t, (0, -0.02), (0.3, -0.12), (1, -0.02))), None, None),
            "b_leg_l": ((toe, 0, 0), move(0, 0.05 * tuck, 0.085 * tuck), None),
            "b_leg_r": ((0.8 * toe, 0, 0), move(0, -0.07 * tuck - 0.02, 0.05 * tuck), None),
            **arms(arm, arm, 0.03 * up, 0.03 * up),
            "b_pom": (turn(lean=-0.25 * (1 - t)), None, None),
        }

    def fall(t):
        # 落下: 腕を横に広げて釣り合いを取り、脚は地面をさがして下へ伸ばす。目は着地点を見る
        flap = 0.05 * wave(t, 2)
        return {
            "b_torso": (turn(lean=0.10, right=0.03 * wave(t)), None, puff(0.03)),
            "b_head": (turn(lean=0.06, right=-0.03 * wave(t)), None, None),
            "b_leg_l": ((0.22, 0, 0), move(0, 0.03 + 0.015 * wave(t), 0.012), None),
            "b_leg_r": ((0.10, 0, 0), move(0, -0.03 - 0.015 * wave(t), 0.018), None),
            **arms((0.27, 0.04, 0.12 + flap), (0.27, 0.04, 0.12 - flap), 0.02, 0.02),
            "b_pom": (turn(lean=0.20 + 0.06 * wave(t, 2)), None, None),
        }

    def land(t):
        # 着地: 膝と股関節を曲げて受け（縮む）、伸びて少し行きすぎ、戻る。腕は遅れて下へ
        down = track(t, (0.0, 0.35), (0.22, 1.0), (0.62, -0.22), (1.0, 0.0))
        arm = mix(loose, (0.27, 0.12, 0.02), track(t, (0, 1.0), (0.3, 0.5), (0.7, -0.1), (1, 0)))
        return {
            "b_torso": (turn(lean=0.03 + 0.16 * max(down, 0)), move(0, 0, -0.050 * down), puff(-0.09 * down)),
            "b_head": (turn(lean=-0.03 + 0.10 * track(t, (0, 0), (0.3, 1), (0.7, -0.3), (1, 0))), move(0, 0, -0.012 * down), None),
            **arms(arm, arm),
            "b_pom": (turn(lean=0.35 * track(t, (0, 0), (0.3, 1), (0.65, -0.5), (1, 0))), None, None),
        }

    def dash(t):
        # 突進: 体を大きく前へ。顔だけ起こして行き先を見る。腕は後ろへ流し、脚は後ろへ伸ばして細かく蹴る
        kick = wave(t)
        return {
            "b_root": (None, move(0, 0, 0.05), None),
            "b_torso": (turn(lean=0.55), move(0, -0.03, 0.0), puff(0.05)),
            "b_head": (turn(lean=-0.42), None, None),
            "b_leg_l": ((-0.60, 0, 0), move(0, -0.12 + 0.07 * kick, 0.05 + 0.02 * kick), None),
            "b_leg_r": ((-0.60, 0, 0), move(0, -0.12 - 0.07 * kick, 0.05 - 0.02 * kick), None),
            **arms((0.20, -0.24, 0.02 + 0.02 * kick), (0.20, -0.24, 0.02 - 0.02 * kick)),
            "b_pom": (turn(lean=-0.45 + 0.08 * wave(t, 2)), None, None),
        }

    def climb(t):
        # 登る: 右手と左足、左手と右足の対で進む。伸ばす手は壁から離して上へ、つかんだら胸へ引き下ろす
        # （広背筋で引き、反対の足で押す）。体は引いている手の側へ寄り、頭が壁に当たらないよう少し反る
        def reach(p):
            """手の高さ（0 = 引ききった、1 = いちばん上）と、壁から離れる量。"""
            p %= 1.0
            if p < 0.58:
                return 1.0 - p / 0.58, 0.0  # つかんでいる間は、体が上がるぶん一定の速さで下がる
            s = (p - 0.58) / 0.42
            return ease(s), math.sin(math.pi * s)

        def arm(p):
            high, off = reach(p)
            return mix((0.22, 0.24, -0.16), (0.10, 0.17, 0.30), high)[:1] + (
                0.29 - 0.05 * high - 0.12 * off, -0.14 + 0.40 * high), 0.07 * high

        def leg(p):
            high, off = reach(p)
            return (0.40 - 0.6 * off, 0, 0), move(0, 0.06 - 0.09 * off, 0.02 + 0.15 * high)

        (right, shrug_r), (left, shrug_l) = arm(t), arm(t + 0.5)
        l_rot, l_loc = leg(t + 0.06)  # 足は手より少し早く踏む（脚 → 腕の順）
        r_rot, r_loc = leg(t + 0.56)
        side = math.cos(TAU * t)  # 右手が上で 1
        pull = 0.018 * math.cos(TAU * 2 * (t - 0.30))
        return {
            "b_root": (None, move(0, -0.10, 0.02 + pull), None),
            "b_leg_l": (l_rot, l_loc, None),
            "b_leg_r": (r_rot, r_loc, None),
            "b_torso": (turn(lean=-0.24, right=-0.10 * side, left=0.10 * side), move(-0.02 * side, 0, 0), puff(pull)),
            "b_head": (turn(lean=0.06, right=0.06 * side, left=-0.16 * side), None, None),
            **arms(right, left, shrug_r, shrug_l, 0.13),
            **pom(t, 0.14, 2),
        }

    def swim(t):
        # 泳ぐ: 両手で水を前から横へかき（かく時は速く、戻す時はゆっくり）、脚は交互に細かくばたつかせる
        sweep = track(t, (0.0, 0.0), (0.38, 1.0), (1.0, 0.0))
        arm = mix((0.08, 0.29, 0.02), (0.28, -0.08, -0.06), sweep)
        glide = wave(t, 1, 0.30)
        kick = wave(t, 3)
        return {
            "b_root": (None, move(0, 0.02 * glide, 0.018 * glide), None),
            "b_torso": (turn(lean=0.32 - 0.05 * sweep), None, puff(0.02 * glide)),
            "b_head": (turn(lean=-0.30 + 0.04 * sweep), None, None),
            "b_leg_l": ((-0.45 + 0.25 * kick, 0, 0), move(0, -0.09 + 0.03 * kick, 0.05 + 0.03 * kick), None),
            "b_leg_r": ((-0.45 - 0.25 * kick, 0, 0), move(0, -0.09 - 0.03 * kick, 0.05 - 0.03 * kick), None),
            **arms(arm, arm),
            **pom(t, 0.12, 1),
        }

    def throw(t):
        # 投げる（docs/adr/0017。手を離すのは 7 フレーム目 = t 6/14）。
        # 右足に乗って胴を右へ開く → 左足へ踏み込む → 腰 → 胴 → 肩 → 手の順に前へ → 振り抜いて戻る
        f = t * 14.0
        hip = track(f, (0, 0), (3, -1.0), (5.2, 0.6), (8, 1.0), (14, 0))
        trunk = track(f, (0, 0), (3.4, -1.0), (6.2, 0.7), (9, 1.0), (14, 0))
        back, high, release = (0.22, -0.17, 0.12), (0.15, -0.02, 0.27), (0.17, 0.17, 0.20)
        through = (-0.02, 0.28, -0.12)
        spots = [(0, loose), (3.6, back), (5.0, high), (6.0, release), (8.6, through), (14, loose)]
        hand_at = tuple(track(f, *[(k, v[i]) for k, v in spots]) for i in range(3))
        guard = mix(loose, (0.18, 0.24, 0.08), track(f, (0, 0), (3.4, 1), (6.5, 0.1), (14, 0)))
        foot = track(f, (0, 0), (3, 0.35), (5.2, 1.0), (10, 1.0), (14, 0))
        raise_ = bump(f, 1.0, 5.2) + 0.6 * bump(f, 10.5, 14.0)
        return {
            "b_torso": (turn(0.03 + 0.10 * trunk, -0.05 * hip, 0.34 * trunk), move(-0.028 * hip, 0.03 * hip, -0.012 * abs(hip)), None),
            "b_head": (turn(-0.03 - 0.06 * trunk, 0.04 * hip, -0.30 * trunk), None, None),
            "b_leg_l": ((0.15 * raise_, 0, 0), move(0, 0.10 * foot, 0.045 * raise_), None),
            "b_leg_r": ((-0.35 * max(0, hip), 0, 0), move(0, -0.03 * foot + 0.05 * max(0, hip), 0.02 * max(0, hip)), None),
            **arms(hand_at, guard, 0.02 * track(f, (0, 0), (5, 1), (9, 0)), 0.0),
            "b_pom": (turn(lean=0.25 * track(f, (0, 0), (4, 1), (7.5, -1), (11, 0.4), (14, 0))), None, None),
        }

    def happy(t):
        # 喜ぶ: しゃがんで力をため → 腕を振り上げて跳び → 縮んで受ける。1 周で 1 回
        up = bump(t, 0.24, 0.70)
        down = track(t, (0, 0.55), (0.14, 1.0), (0.26, -0.7), (0.5, -0.1), (0.68, 0.0), (0.80, 1.0), (1.0, 0.55))
        lift = track(t, (0, 0.55), (0.12, 0.15), (0.34, 1.0), (0.66, 0.95), (0.86, 0.45), (1.0, 0.55))
        shake = 0.05 * wave(t, 4) * lift
        toe = track(t, (0.16, 0.0), (0.26, -0.55), (0.5, -0.2), (0.70, 0.15), (0.78, 0.0))
        tuck = bump(t, 0.28, 0.68)
        return {
            "b_root": (None, move(0, 0, 0.20 * up), None),
            "b_torso": (turn(0.12 * max(down, 0), 0.05 * wave(t)), move(0, 0, -0.045 * max(down, 0)), puff(-0.07 * down)),
            "b_head": (turn(-0.10 * up + 0.05 * max(down, 0), -0.08 * wave(t)), None, None),
            "b_leg_l": ((toe, 0, 0), move(-0.02 * tuck, 0.02 * tuck, 0.05 * tuck), None),
            "b_leg_r": ((toe, 0, 0), move(0.02 * tuck, -0.02 * tuck, 0.05 * tuck), None),
            **arms(mix((0.25, 0.04, -0.14), (0.18 + shake, 0.10, 0.24), lift),
                   mix((0.25, 0.04, -0.14), (0.18 - shake, 0.10, 0.24), lift), 0.03 * lift, 0.03 * lift),
            "b_pom": (turn(lean=0.35 * wave(t, 1, 0.45)), None, None),
        }

    for name, frames, pose in (
        ("idle", 72, idle), ("walk", 16, walk), ("run", 10, run), ("jump", 10, jump), ("fall", 16, fall),
        ("land", 8, land), ("dash", 6, dash), ("climb", 14, climb), ("swim", 28, swim), ("throw", 14, throw),
        ("happy", 24, happy),
    ):
        sampled(rig, name, frames, pose)


# --- 動物 --------------------------------------------------------------------------------
# 長さはどれも背丈 h に対する割合。gait: hop は両足で跳ぶ、step は左右交互。
SPECIES = {
    # うさぎ: 太ももと長い足の跳ぶ体。前足は小さく、進むのは後ろ足のひと蹴り。耳は軽くて長く、よく遅れる
    "bunny": {"gait": "hop", "frames": 14, "stride": 0.26, "leap": 0.13, "arms": "arm", "arm": 0.35,
              "breath": 0.020, "lag": 0.42, "look": 0.45, "hop": (24, 0.33), "happy": (20, 0.26), "ankle": 0.13},
    # ひつじ: 毛で上が重く、足は細く間がせまい。小さな歩幅で、足を高く上げずにとことこ。頭は歩みに合わせてうなずく
    "lamb": {"gait": "step", "frames": 16, "stride": 0.15, "lift": 0.045, "duty": 0.6, "roll": 0.055, "sway": 0.016,
             "nod": 0.07, "twist": 0.05, "lean": 0.04, "arms": "arm", "arm": 0.30, "breath": 0.028, "lag": 0.20,
             "look": 0.38, "hop": (20, 0.13), "happy": (24, 0.17), "ankle": 0.13},
    # もぐら: 幅が広く脚がごく短い。左右へ大きく体重を移さないと足が上がらない。掘る腕は太く、大きく振る
    "mole": {"gait": "step", "frames": 20, "stride": 0.13, "lift": 0.040, "duty": 0.64, "roll": 0.13, "sway": 0.035,
             "nod": 0.02, "twist": 0.10, "lean": 0.07, "arms": "arm", "arm": 0.42, "breath": 0.032, "lag": 0.0,
             "look": 0.32, "hop": (18, 0.10), "happy": (24, 0.13), "jump": 18, "ankle": 0.115, "push": 0.22},
    # 芽の精: 丸くて軽い。つま先立ちの小刻みな足どりで、羽を少し開いて釣り合いを取る。芽が遅れてしなる
    "sprout": {"gait": "step", "frames": 14, "stride": 0.12, "lift": 0.050, "duty": 0.52, "roll": 0.07, "sway": 0.014,
               "nod": 0.02, "twist": 0.04, "lean": 0.05, "arms": "wing", "fold": -0.50, "arm": 0.24, "breath": 0.026,
               "lag": 0.26, "look": 0.45, "hop": (18, 0.12), "happy": (24, 0.14), "jump": 18, "ankle": 0.115, "push": 0.22},
    # ひな: 鳥の足。足どりが速く、頭は体が進む間その場に残してから、すっと前へ出す（景色を止めて見るため）
    "chick": {"gait": "step", "frames": 12, "stride": 0.16, "lift": 0.060, "duty": 0.55, "roll": 0.06, "sway": 0.016,
              "nod": 0.0, "peck": 0.035, "twist": 0.06, "lean": 0.08, "arms": "wing", "fold": -0.50, "arm": 0.16,
              "breath": 0.024, "lag": 0.22, "look": 0.55, "hop": (18, 0.12), "happy": (24, 0.14), "jump": 18, "ankle": 0.115},
    # 願いの生き物: 頭と体が 1 つの丸い体。足はごく短いので、体ごと左右へ転がすように傾けて歩く。芽が遅れて揺れる
    "wish": {"gait": "step", "frames": 16, "stride": 0.15, "lift": 0.050, "duty": 0.6, "roll": 0.11, "sway": 0.02,
             "nod": 0.0, "twist": 0.08, "lean": 0.05, "arms": "wing", "fold": 0.0, "arm": 0.30, "breath": 0.026,
             "lag": 0.30, "look": 0.55, "hop": (18, 0.13), "happy": (20, 0.20), "ankle": 0.06},
    # その子ども: 体が小さいぶん足どりが速く、よく弾む
    "kit": {"gait": "step", "frames": 12, "stride": 0.14, "lift": 0.065, "duty": 0.56, "roll": 0.14, "sway": 0.02,
            "nod": 0.0, "twist": 0.10, "lean": 0.05, "arms": "wing", "fold": 0.0, "arm": 0.40, "breath": 0.032,
            "lag": 0.38, "look": 0.60, "hop": (18, 0.16), "happy": (20, 0.24), "ankle": 0.06},
}


def animal(rig, kind, h):
    p = SPECIES[kind]
    bones = {b.name for b in rig.pose.bones}
    limb = "b_" + p["arms"] + "_"
    ankle = p["ankle"] * h
    push = p.get("push", 0.6)  # 踏み切りで踵が上がる角度。足が腹に近い体は、腹まで引かれないよう小さく

    def limbs(right, left):
        """腕は前後に振る（+ が前）。羽は横へ上げる（+ が上。たたんだ姿勢が fold）。"""
        if p["arms"] == "wing":
            return {limb + "r": ((0, 0, p["fold"] + right), None, None), limb + "l": ((0, 0, -p["fold"] - left), None, None)}
        return {limb + "r": ((right, 0, 0), None, None), limb + "l": ((left, 0, 0), None, None)}

    def lagging(fall, side=0.0):
        """揺れもの。fall: 体が落ちて置いていかれる向きを +（上へ残る）、side: 横揺れ。"""
        k = p["lag"]
        out = {}
        for s, sign in (("l", -1), ("r", 1)):
            if "b_ear_" + s in bones:
                # 立った耳（うさぎ）は前後に、横へ出た耳（ひつじ）は上下にしなる
                rot = turn(lean=k * fall, right=0.4 * k * side) if kind == "bunny" else (0, 0, sign * k * fall)
                out["b_ear_" + s] = (rot, None, None)
        for leaf in {"b_leaf", "b_sprout"} & bones:
            out[leaf] = (turn(lean=k * fall, right=k * side), None, None)
        if "b_tail" in bones:
            out["b_tail"] = ((-0.8 * k * fall, 0, k * side), None, None)
        return out

    def both(pitch, forward, up):
        rot = (pitch, 0, 0)
        loc = move(0, (forward - p["ankle"] * math.sin(pitch)) * h, (up + p["ankle"] * (math.cos(pitch) - 1)) * h)
        return {"b_foot_l": (rot, loc, None), "b_foot_r": (rot, loc, None)}

    def idle(t):
        breath = 0.5 - 0.5 * math.cos(TAU * 2 * t)
        shift = wave(t)
        glance = 0.0
        if kind == "chick":  # 鳥は目をあまり動かせないので、頭ごと、かくっと向きを変えて止まる
            glance = 0.22 * track(t, (0.10, 0), (0.14, 1), (0.42, 1), (0.46, -0.8), (0.74, -0.8), (0.79, 0))
        elif kind == "mole":  # 目が弱く、鼻でさがす
            glance = 0.05 * wave(t, 8) * bump(t, 0.35, 0.65)
        elif kind != "sprout":
            glance = 0.12 * wave(t, 1, 0.15)
        out = {
            "b_body": (turn(right=0.022 * shift), move(0.008 * h * shift), puff(p["breath"] * breath, -0.7)),
            "b_head": (turn(lean=glance if kind == "mole" else 0.02 * breath, right=-0.03 * shift,
                            left=0.0 if kind == "mole" else glance), None, None),
            **limbs(0.05 * breath, 0.05 * breath),
            **lagging(0.10 * wave(t, 2, 0.2), 0.25 * wave(t, 1, 0.15)),
        }
        if kind == "bunny":  # 片耳だけ、音のしたほうへ
            flick = track(t, (0.55, 0), (0.60, 1), (0.70, 1), (0.76, 0))
            out["b_ear_l"] = (turn(lean=0.10 * wave(t, 2, 0.2) * p["lag"], right=-0.22 * flick), None, None)
        return out

    def walk(t):
        duty, mid = p["duty"], p["duty"] / 2.0
        onto = math.cos(TAU * (t - mid))
        swing = math.cos(TAU * t)
        sink = -0.018 * (0.5 + 0.5 * math.cos(TAU * 2 * (t - mid)))
        l_rot, l_loc = step(t, p["stride"] * h, p["lift"] * h, duty, ankle, 0.0, 0.35)
        r_rot, r_loc = step(t + 0.5, p["stride"] * h, p["lift"] * h, duty, ankle, 0.0, 0.35)
        head = None
        if p.get("peck"):  # 支えの間は後ろへ残り、踏みかえで前へ出る
            q = (2 * t) % 1.0
            head = move(0, p["peck"] * h * track(q, (0, -1), (0.28, 1), (1.0, -1)), 0)
        return {
            "b_foot_l": (l_rot, l_loc, None),
            "b_foot_r": (r_rot, r_loc, None),
            "b_body": (turn(p["lean"], -p["roll"] * onto, p["twist"] * swing), move(-p["sway"] * h * onto, 0, sink * h), puff(1.5 * sink)),
            "b_head": (turn(-p["lean"] + p["nod"] * wave(t, 2, 0.12), 0.85 * p["roll"] * onto, -0.9 * p["twist"] * swing), head, None),
            **(limbs(p["arm"] * swing, -p["arm"] * swing) if p["arms"] == "arm" else limbs(p["arm"] * (0.5 + 0.5 * onto), p["arm"] * (0.5 - 0.5 * onto))),
            **lagging(0.7 * wave(t, 2, 0.30), 0.5 * wave(t, 1, 0.30)),
        }

    def bound(t):
        # うさぎの進み方: しゃがむ → 両足で蹴る → 足は後ろへ残る → 前へ引き寄せて着く
        up = bump(t, 0.22, 0.80)
        crouch = track(t, (0, 1.0), (0.12, 0.8), (0.24, -0.8), (0.5, 0.0), (0.78, -0.1), (0.92, 1.0), (1, 1.0))
        half = p["stride"] / 2.0
        forward = track(t, (0, 0.6 * half), (0.22, -half), (0.36, -1.2 * half), (0.72, 1.2 * half), (0.80, half), (1, 0.6 * half))
        pitch = track(t, (0.05, 0), (0.24, -push), (0.45, -0.8 * push), (0.72, 0.5 * push), (0.84, 0), (1, 0))
        root = p["leap"] * up
        planted = 1.0 if t < 0.2 or t > 0.82 else 0.0
        return {
            "b_root": (None, move(0, 0, root * h), None),
            "b_body": (turn(lean=track(t, (0, 0.20), (0.24, 0.02), (0.45, 0.10), (0.78, 0.0), (1, 0.20))), move(0, 0, -0.03 * h * max(crouch, 0)), puff(-0.07 * crouch)),
            "b_head": (turn(lean=-0.8 * track(t, (0, 0.20), (0.24, 0.02), (0.45, 0.10), (0.78, 0.0), (1, 0.20))), None, None),
            **both(pitch, forward, 0.03 * bump(t, 0.3, 0.7) * (1 - planted)),
            **limbs(p["arm"] * track(t, (0, -0.3), (0.3, 0.5), (0.7, 1.0), (1, -0.3)), p["arm"] * track(t, (0, -0.3), (0.3, 0.5), (0.7, 1.0), (1, -0.3))),
            **lagging(track(t, (0, 0.3), (0.12, 0.5), (0.36, -1.0), (0.62, -0.2), (0.86, 0.7), (1, 0.3))),
        }

    def look(t):
        # 見回す: 頭が先に向き、体は遅れてついていく。止まって見てから反対へ
        head = track(t, (0, 0), (0.16, 1), (0.40, 1), (0.60, -1), (0.84, -1), (1, 0)) * p["look"]
        body = track(t, (0.06, 0), (0.26, 1), (0.42, 1), (0.68, -1), (0.86, -1), (1, 0)) * p["look"] * 0.35
        tall = bump(t, 0.05, 0.95) * 0.03  # 背伸び
        lead = turn(lean=-0.10 * bump(t, 0.1, 0.9), right=-0.10 * head, left=head)
        if kind == "bunny":  # 岩棚から下をのぞく
            lead = turn(lean=0.34 * track(t, (0, 0), (0.25, 1), (0.78, 1), (1, 0)), left=0.35 * head)
        out = {
            "b_body": (turn(left=body if "b_head" in bones else 0.5 * (head + body / 0.35)), None, puff(tall)),
            "b_head": (lead, None, None),
            **limbs(0.08 * bump(t, 0.1, 0.9), 0.08 * bump(t, 0.1, 0.9)),
            **lagging(-0.15 * bump(t, 0, 1), -0.8 * track(t, (0.05, 0), (0.18, 1), (0.36, 0), (0.60, -1), (0.8, 0))),
        }
        return out

    def leap(height, arms_up):
        def pose(t):
            up = bump(t, 0.26, 0.74)
            crouch = track(t, (0, 0), (0.17, 1.0), (0.28, -0.9), (0.5, 0.0), (0.72, -0.2), (0.83, 0.9), (0.94, -0.12), (1, 0))
            pitch = track(t, (0.18, 0), (0.29, -push), (0.5, -0.4 * push), (0.72, 0.33 * push), (0.80, 0))
            reach = arms_up * track(t, (0, 0), (0.17, -0.35), (0.34, 1.0), (0.68, 0.9), (0.85, 0.1), (1, 0))
            return {
                "b_root": (None, move(0, 0, height * h * up), None),
                "b_body": (turn(lean=0.12 * max(crouch, 0)), move(0, 0, -0.025 * h * max(crouch, 0)), puff(-0.09 * crouch)),
                "b_head": (turn(lean=-0.10 * max(crouch, 0) - 0.08 * up), None, None),
                **both(pitch, 0.0, 0.03 * up),
                **limbs(reach, reach),
                **lagging(track(t, (0, 0), (0.17, 0.3), (0.34, -1.0), (0.58, 0.1), (0.76, 1.0), (0.90, -0.4), (1, 0))),
            }

        return pose

    def happy(t):
        base = leap(p["happy"][1], 1.0 if p["arms"] == "arm" else 1.1)(t)
        cheer = wave(t)
        rot, loc, scale = base["b_head"]
        base["b_head"] = ((rot[0], rot[1], rot[2] + 0.12 * cheer), loc, scale)
        if p["arms"] == "wing":  # 羽は跳ぶ間にぱたぱた
            beat = track(t, (0, 0.1), (0.2, 0.0), (0.30, 1.15), (0.42, 0.2), (0.54, 1.15), (0.66, 0.3), (0.76, 0.9), (1, 0.1))
            base.update(limbs(beat, beat))
        elif kind == "mole":  # 掘る腕を左右交互に
            dig = 0.7 * wave(t, 3)
            base.update(limbs(0.5 + dig, 0.5 - dig))
        else:  # 両腕を横へ上げる
            raise_ = track(t, (0, 0.3), (0.17, 0.0), (0.34, 1.0), (0.7, 0.9), (1, 0.3))
            base[limb + "r"] = ((0.3 * raise_, 0, 0.75 * raise_), None, None)
            base[limb + "l"] = ((0.3 * raise_, 0, -0.75 * raise_), None, None)
        return base

    def jump(t):
        # 高さは物理の側で決まるので、体の骨（b_root）は動かさない。伸びて踏み切り、脚をたたみ、広げて降りる
        stretch = track(t, (0, 0.05), (0.15, 0.08), (0.5, 0.0), (1, 0.03))
        tuck = track(t, (0, 0), (0.3, 1), (0.65, 0.9), (1, 0.25))
        pitch = track(t, (0, -push), (0.4, -0.75 * push), (1, 0.25 * push))
        if p["arms"] == "wing":  # 打ち下ろしは速く、引き上げはたたみ気味に
            beat = track(t, (0, 0.25), (0.17, 1.28), (0.33, 0.15), (0.50, 1.20), (0.66, 0.15), (0.83, 1.05), (1, 0.75))
            wings = limbs(beat, beat)
        else:
            paddle = track(t, (0, 0), (0.25, 1.0), (1, 0.55))
            wings = {limb + "r": ((0.35 * paddle, 0, 0.55 * paddle), None, None), limb + "l": ((0.35 * paddle, 0, -0.55 * paddle), None, None)}
        return {
            "b_body": (turn(lean=track(t, (0, 0.12), (0.5, 0.05), (1, -0.02))), None, puff(stretch)),
            "b_head": (turn(lean=track(t, (0, -0.14), (0.5, -0.04), (1, 0.10))), None, None),
            **both(pitch, 0.02 * tuck, 0.055 * tuck),
            **wings,
            **lagging(track(t, (0, -0.8), (0.4, 0.0), (1, 0.9))),
        }

    def have(pose):
        """この体に無い骨（頭の分かれていない体など）の動きは省く。"""
        return lambda t: {bone: key for bone, key in pose(t).items() if bone in bones}

    sampled(rig, "idle", 72, have(idle))
    sampled(rig, "walk", p["frames"], have(bound if p["gait"] == "hop" else walk))
    sampled(rig, "look", 44 if kind == "bunny" else 64, have(look))
    sampled(rig, "hop", p["hop"][0], have(leap(p["hop"][1], 0.5)))
    sampled(rig, "happy", p["happy"][0], have(happy))
    if "jump" in p:
        sampled(rig, "jump", p["jump"], have(jump))
