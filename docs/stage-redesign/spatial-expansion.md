# Campaign spatial expansion

The existing stage IDs, save/reward contracts, and ability ladder are the contract. This is the ordinary solo/co-op campaign; archived Classic rooms are unchanged. Preserve required operations while giving players room to see the next job, work an angle, and recover. No AI playthroughs.

| World | Spatial grammar | Recurring reveal |
| --- | --- | --- |
| W1 · meadow | Crop lanes, terraces, hedgebanks, low loading courts; the quarry is cut into the hill rather than another farm | Through crops at ground level, both banks from the ridge; rocks show where ledges originally hid |
| W2 · bell valley | Acoustic bowl, stone benches, bell balconies; pockets separated by ravines | First the bell canopy, then the line between source and receiver |
| W3 · floating islands | Mooring necks, split-elevation beaches, loading shelves, exposed wind baffles | Sheltered loading spaces opening on a floating crossing |
| W4 · animal forest | Root hollows and animal floors beneath clearings, ridge and canopy shelves for people | Look from a shelf to a route the animal can use; don't obscure nest or throw cues |
| W5 · sign gardens | Walled courts and raised terrace walks; ruined fort uses penetrable rooms, inner yard and rampart | See routes framed by portals, then understand adjoining courts from a change in height |
| W6 · mist peaks | Rock switchbacks, narrow passes and waystations around the existing climbing/warp sequence | Cliff pulls back to show the next warp/signal bank; keep recovery sheltered |
| W7 · cloud/water peaks | High dry shelves versus wet towpaths and landing basins | River/current at water level, next landing from the dry bank |
| W8 · summit | Tower interiors and galleries, distinct crossings, summit concourse | Inside to outside and back; know the next objective before stepping out |
| O1 · workshop | Machine pits, loading bays and overhead catwalk surfaces | Hear/see one machine action from the gallery and approach it from below |
| O2 · sky | Lee pockets, suspended shelves and tower-level reveals | Read a wind lane from safe height; no scenery confused with a usable bridge |
| O3 · greenhouse | Raised beds, crop aisles, canal docks and greenhouse frames | Doors frame successive plant shelves and open a cross-section of the canal |

Use original geometry, project models and new primitive meshes only. Every changed stage owns its dimensions, terrain, landmark and gameplay intent, not a global scale factor. Existing hazard, latch, objective and checkpoint identities stay in place unless explicitly called out; any new checkpoint must keep the underlying objective state and remain on reliable ground. Distances and choices here are designed/checked against stage data; enjoyment and perceived size still need a human play session.

## Implementation ledger

| Stage | Vertical move and reveal | Landmark and gameplay change | Implementation |
| --- | --- | --- | --- |
| W1-1 `intro_jump_lend` | Two existing 2 m climbs; meadow wings open onto first and second ledge in sequence | Paired low field edges and a framed taller back ridge; same two lend actions, no new prerequisite or detour | +147 m²; tutorial start unchanged |
| W1-2 `relay_carry` | One-step farm risers and return toward bouncer; 2 m working apron lets players view the turn approach from the west | Seed rows and the outer barnward ledge; unobstructed lower approach or cross the field from above, then use the same single-J relay | +192 m²; solo approach moved |
| W1-3 `w1_lift_steps` | Lower loading court versus the middle ledge shoulder and distant upper overlook | Stepped retaining edge and corn court; leave the animal's shared lane alone so the two stone operations remain distinct | +168 m²; solo approach moved |
| W1-4 `w1_push_path` | Low east trench work lane sits apart from 2 m cutting bench; upper west orchard exposes the second ditch line | Trench banks and hedges; room to choose a side and retreat after cutting a stone, without filling the ditch | +160 m²; solo approach moved |
| W1-5 `hill_top` | Lower saddle fans out toward two established climbs; west hill shoulder gives a view across both sockets and bridge | Raised field ends frame both alternatives instead of sending players to the same ramp | +227 m²; solo approach moved |
| W1-6 `quarry` | Lower haul court, 2 m inspection shelf and 4 m upper spoil shelf | Striated outcrops; floor/upper jobs remain physically separate and staged, both bridge segments still need their plates | +182 m²; solo approach moved |

The additions below use the original ground as their destination. Dual openings intentionally reconnect to the same working bank; they do not form a new fixed crossing around a gate. Sub-floor ramps can be walked out of without Jump. Start moves refer to solo only; co-op role starts and the underlying puzzles remain. Stage IDs, save and reward keys, puzzle actors/resources, existing solid terrain, goals, mechanisms, winds, water, and checkpoints retain their baseline definitions.

### W2 · Bell Valley

| Stage | Level changes, landmark, and intended play | Working-bank joins (x, y, z) | Added ground / arrival |
| --- | --- | --- | --- |
| W2-1 `bell_valley` | 鐘前の窪んだ円形広場と向こう岸の石棚。低い石路で壁の外へ回り、高棚から二枚の橋を見通す。鐘・板の作業順はそのまま。 | (-4, 0, 6) / (7, 0, -4); 1/2 with second doorway | +104 m²; solo approach moved; 2 escape inclines |
| W2-2 `w2_echo_bells` | 反響の石段と横の窪地。鐘と石の信号角度を背後と高い縁の二カ所から把握する。信号範囲は変えない。 | (-2, 0, 9) / (9, 2, -5); 2/2 with second doorway | +118 m²; solo approach moved; 2 escape inclines |
| W2-3 `three_bells` | 向かい合う鐘の南広場と北合流の半円棚。坂上から両方を見て低い円弧へ戻る。鐘による左右橋の応答を残す。 | (4, 0, 10) / (-10, 0, -13); 2/2 with second doorway | +148 m²; solo approach moved; 2 escape inclines |
| W2-4 `w2_rolling_shots` | 石の角に向かう搬入窪地と上の見張り場。押す側の準備を平場と石段で切り替え、橋の板は省略しない。 | (-4, 0, 9) / (-11, 2, -7); 2/2 with second doorway | +111 m²; solo approach moved; 2 escape inclines |
| W2-5 `w2_timed_bells` | 時鐘の手前に小劇場、待機島に弧状席。渡る前に距離を見返し、時間切れから戻せる。時限橋の区間は広げない。 | (-4, 0, 9) / (-4, 3, -9); 1/2 with second doorway | +105 m²; solo approach moved; 2 escape inclines |
| W2-6 `windy_ridge` | 南西の尾根の階段と鞍部下の切れ込み。東の低い棚から箱の位置を読むか、西の高い縁から次の台を見る。 | (-2, 0, 9) / (-11, 4, -17); 2/2 with second doorway | +148 m²; solo approach moved; 2 escape inclines |

### W3 · Floating Islands

| Stage | Level changes, landmark, and intended play | Working-bank joins (x, y, z) | Added ground / arrival |
| --- | --- | --- | --- |
| W3-1 `w4_nut_toss` | 木の実の手前を風よけ付き荷揚げ庭へ。低い投げ手の寄り道と高い支度段、着弾先の見える切れ目を分ける。 | (-1, 0, 9) / (-8, 2, 4); 2/2 with second doorway | +124 m²; solo approach moved; 2 escape inclines |
| W3-2 `w3_shuttle_cove` | 往復路の西陰に桟橋下の作業床、東に高い受け桟橋。待つときも送り出すときも風路が見える。 | (-7, 1, 6) / (14, 1, -3); 2/2 with second doorway | +142 m²; solo approach moved; 2 escape inclines |
| W3-3 `floating_isles` | 屋根のない荷さばき棚と着地島の港。東西どちらを選ぶか高い縁で見渡す。既存の離れ島間を固定床でつながない。 | (-7, 0, -5) / (-2, 2, -19); 1/2 with second doorway | +96 m²; original start, optional work routes; 1 escape incline |
| W3-4 `w3_wind_path` | 帆のような風よけの下を曲がり、上の足場で吹き抜けを読む。風の角度と箱ストッパーは保存。 | (0, 0, 9) / (8, 0, -9); 2/2 with second doorway | +130 m²; solo approach moved; 2 escape inclines |
| W3-5 `w3_gap_relay` | 投げ手の高い荷台、受け手の一段下に荷ほどき場。対岸を直接結ばず、渡した後で会う角を見える形にする。 | (-7, 0, 6) / (0, 0, -21); 2/2 with second doorway | +144 m²; solo approach moved; 2 escape inclines |
| W3-6 `w3_cloud_corridor` | 往復港の低い奥行きと終盤島の見張り棚。便を待つ段と信号の開く向きを読む高い場所を別に置く。 | (-2, 1, 11) / (-5, 1, -31); 2/2 with second doorway | +166 m²; solo approach moved; 2 escape inclines |

### W4 · Animal Forest

| Stage | Level changes, landmark, and intended play | Working-bank joins (x, y, z) | Added ground / arrival |
| --- | --- | --- | --- |
| W4-1 `w3_dash_beach` | 海岸林の根をくぐる低い道と切株から最初の離陸向きを見る小丘。ダッシュの谷幅はそのまま。 | (-2, 0, 7) / (11, 0, -8); 2/2 with second doorway | +122 m²; solo approach moved; 2 escape inclines |
| W4-2 `w4_creature_ladder` | 斜面下の根道と高い巣棚。安定した低い足場から動物の石を調整し、高い縁から段の終点を見返す。 | (-9, 0, 6) / (4, 9, -16); 2/2 with second doorway | +159 m²; solo approach moved; 2 escape inclines |
| W4-3 `creature_nest` | 二つの林縁と木陰の下見。西は動物、東は人の高さの違いが切株の列越しに見える。 | (-2, 0, 9) / (13, 2, -9); 2/2 with second doorway | +146 m²; solo approach moved; 2 escape inclines |
| W4-4 `w4_weight_plates` | 羊の低い草地と石を待つ上の舞台。足場の下に広い、安全な石持ち替えスペースを作る。 | (-8, 1, 6) / (-5, 1, -19); 2/2 with second doorway | +133 m²; solo approach moved; 2 escape inclines |
| W4-5 `w4_herd_path` | 囲いの外の根道と見晴らしの林床。複数の動物を確認できるが、脱落した動物や未成立の橋を飛ばせない。 | (-2, 1, 9) / (25, 1, 2); 2/2 with second doorway | +159 m²; solo approach moved; 2 escape inclines |
| W4-6 `w4_deep_forest` | 入口に切株の岬、対岸に檻の作業下段。枝の隙間から両岸の担当が互いを読む。檻下のクリア判定維持。 | (-2, 1, 11) / (26, 1, 2); 2/2 with second doorway | +200 m²; solo approach moved; 2 escape inclines |

### W5 · Sign Gardens

| Stage | Level changes, landmark, and intended play | Working-bank joins (x, y, z) | Added ground / arrival |
| --- | --- | --- | --- |
| W5-1 `w5_first_signs` | 練習庭に門と石壁、社の脇の見張り台。床の道は札の学習へ、上側は向きを見るための脇道。 | (-2, 0, 10) / (-2, 2, -19); 2/2 with second doorway | +150 m²; solo approach moved |
| W5-2 `w5_range_signs` | 範囲札の庭に壁沿いの段道と下の見張り廊。三枚の板は展望だけで成立しない。 | (-2, 0, 11) / (-2, 2, -23); 2/2 with second doorway | +151 m²; solo approach moved |
| W5-3 `ban_garden` | 庭門の内室と社の横の煉瓦通路。ブーツを使う高棚を壁の切れ目で見せ、従来の橋を残す。 | (-2, 0, 9) / (-2, 4, -25); 2/2 with second doorway | +178 m²; solo approach moved |
| W5-4 `w5_ice_garden` | 氷庭に滑りの外側の歩廊、乾いた低い作業場。石の停止場所への見通しを分ける。 | (-2, 0, 12) / (11, 3, -10); 2/2 with second doorway | +140 m²; solo approach moved |
| W5-5 `w5_sign_relay` | 庭の黒門から向こう岸の高い引き込み口まで。扉が開く前に別の室から荷の位置が見える。 | (-2, 0, 12) / (13, 0, -9); 2/2 with second doorway | +165 m²; solo approach moved |
| W5-6 `ruined_fort` | 砦外庭から屋根付きの狭い門を抜け、脇の石段で櫓の見張り棚に出る。要石の三×三と石の落ち口を保持。 | (-2, 0, 13) / (-19, 0, -10); 2/2 with second doorway | +214 m²; solo approach moved |

### W6 · Mist Peaks

| Stage | Level changes, landmark, and intended play | Working-bank joins (x, y, z) | Added ground / arrival |
| --- | --- | --- | --- |
| W6-1 `w6_warp_stones` | 西の岩棚を二段折れで登る待機道、転送先に下見のベンチ。転送出口は元の崖と条件のまま。 | (-9, 0, 7) / (-1, 0, -17); 2/2 with second doorway | +161 m²; solo approach moved |
| W6-2 `w6_misty_terraces` | 霧の見張り岩を回り込む段丘。時鐘の再試行は低い休憩場で、門の先は岩の隙間から見える。 | (-8, 0, 13) / (15, 2, -15); 2/2 with second doorway | +183 m²; solo approach moved |
| W6-3 `w6_peak_bells` | 山麓の往復しやすい上段と鐘峰の横の低い待機場。視点移動で局所信号と遠い次峰を区別する。 | (-2, 0, 15) / (4, 4, -25); 2/2 with second doorway | +178 m²; solo approach moved |
| W6-4 `long_expedition` | 広い遠征の荷継ぎ場と崖沿い展望。繰り返す四つの鐘を似た袋道でなく二つの高さで見つける。 | (-2, 0, 13) / (13, 3, -24); 2/2 with second doorway | +206 m²; solo approach moved |

### W7 · Cloud and Water

| Stage | Level changes, landmark, and intended play | Working-bank joins (x, y, z) | Added ground / arrival |
| --- | --- | --- | --- |
| W7-1 `w6_river_run` | 入水前の低い船支度場と北岸の乾いた段丘。使う土手の高さが違い、泳ぎと筏の選択を残す。 | (-2, 0, 13) / (13, 2, -13); 2/2 with second doorway | +180 m²; solo approach moved; 2 escape inclines |
| W7-2 `w6_long_ridge` | 長い尾根の外側に階段付き荷台と下の待機棚。陸で足ひれと浮く力の切替前に次の着地を見える位置を作る。 | (-2, 0, 39) / (7, 0, -14); 1/2 with second doorway | +168 m²; solo approach moved; 2 escape inclines |
| W7-3 `w7_summit_1` | 峰のふもとの高い朝台と低い風待ち場。重さ・浮くの担当が別の高さから同じ風路を読める。 | (-2, 1, 11) / (-17, 0, -15); 2/2 with second doorway | +165 m²; solo approach moved; 2 escape inclines |
| W7-4 `w7_summit_2` | 雲の下の支度段と受入側の乾いた上段。手放す前に次の乗り継ぎを横から見る。 | (-2, 1, 9) / (9, 0, -14); 2/2 with second doorway | +150 m²; solo approach moved; 2 escape inclines |
| W7-5 `w7_summit_4` | 手前の岩の高みと川の対岸の低い立ち会い桟橋。川を越す三つの既存手段は別々に残る。 | (-2, 1, 9) / (20, 1, -13); 2/2 with second doorway | +193 m²; solo approach moved; 2 escape inclines |

### W8 · Summit

| Stage | Level changes, landmark, and intended play | Working-bank joins (x, y, z) | Added ground / arrival |
| --- | --- | --- | --- |
| W8-1 `w7_summit_3` | 塔の外から一階の影を通り、脇の階段で上部ギャラリー。風箱の作業と時鐘への転換を相互に見通せる。 | (0, 0, 11) / (-9, 4, -16); 2/2 with second doorway | +187 m²; solo approach moved |
| W8-2 `w7_summit_5` | 川前の門・跨がないギャラリー・北側の整備室。二枚の板と各担当の合流を建築の横から読ませる。 | (-2, 1, 9) / (9, 1, -23); 2/2 with second doorway | +201 m²; solo approach moved |
| W8-3 `w7_summit_6` | 祭りの前庭と頂上会廊。塔屋は出口の次の空を切り取り、最後は合流床に戻る。祭りの発火条件は固定。 | (-2, 1, 11) / (-3, 6, -80); 2/2 with second doorway | +274 m²; solo approach moved |

### O1 · Workshop

| Stage | Level changes, landmark, and intended play | Working-bank joins (x, y, z) | Added ground / arrival |
| --- | --- | --- | --- |
| O1-1 `o1_1` | 積荷台の下に機械ピット、上に足場。歯車の回避・仕事が別の高さから読みやすい。 | (-2, 0, 13) / (9, 0, -12); 2/2 with second doorway | +125 m²; solo approach moved; 2 escape inclines |
| O1-2 `o1_2` | 同期装置の作業床と梁の上の観測路。時計と受け足場を片側から誤認しない視点を増やす。 | (-9, 0, 8) / (-9, 0, -8); 2/2 with second doorway | +150 m²; solo approach moved; 2 escape inclines |
| O1-3 `o1_3` | 秤の受入溜まりと機械棚。段を上下して箱を引き渡す余地を作り、最後は重量を載せてから進む。 | (-2, 0, 14) / (-8, 0, 3); 2/2 with second doorway | +139 m²; solo approach moved; 2 escape inclines |
| O1-4 `o1_4` | 歯車の大きい上部廊と床下窪地。札を預かる場所を左右と高さで分けて覚えられる。 | (-7, 0, 7) / (-9, 0, -9); 2/2 with second doorway | +139 m²; solo approach moved; 2 escape inclines |
| O1-5 `o1_5` | 工房の扉前の部材場と高い制御デッキ。西レバーと東板の位置が、門を開ける前から読める。 | (-2, 0, 9) / (-8, 0, -15); 2/2 with second doorway | +175 m²; solo approach moved; 2 escape inclines |

### O2 · Sky

| Stage | Level changes, landmark, and intended play | Working-bank joins (x, y, z) | Added ground / arrival |
| --- | --- | --- | --- |
| O2-1 `o2_1` | 風向計の基部の下見と島側の高い見張り。浮く前の視点が増えるが横風を回り込む固定橋はない。 | (-2, 0, 11) / (1, 2, -51); 2/2 with second doorway | +116 m²; solo approach moved; 2 escape inclines |
| O2-2 `o2_2` | 草の荷継ぎ台と長橋終点の低い待合。橋を脇から読む場所を作り、既存の正面橋・上回りを固定床で置き換えない。 | (-2, 0, 11) / (0, 2, -81); 2/2 with second doorway | +147 m²; solo approach moved; 2 escape inclines |
| O2-3 `o2_3` | 落下区間の上駅と受け側の風裏。立つ高さで落ち先が変わる導入を立体的に見せるが既存の落下線は維持。 | (-2, 8, 7) / (2, 2, -12); 2/2 with second doorway | +105 m²; solo approach moved; 2 escape inclines |
| O2-4 `o2_4` | 塔上の下見窪地と風壁の先の高い着地テラス。待ってダッシュを戻す間に向こうの足場を見渡す。 | (-2, 9, 7) / (-2, 2, -45); 2/2 with second doorway | +137 m²; solo approach moved; 2 escape inclines |
| O2-5 `o2_5` | 装備倉庫の高い風よけと渦の先の足元が広い棚。装備を回収する選択と帰り道の見え方を分ける。 | (-2, 0, 11) / (-2, 8, -69); 2/2 with second doorway | +185 m²; solo approach moved; 2 escape inclines |

### O3 · Greenhouse

| Stage | Level changes, landmark, and intended play | Working-bank joins (x, y, z) | Added ground / arrival |
| --- | --- | --- | --- |
| O3-1 `o3_1` | くぼんだ苗床と温室フレームの側廊。扉前の高さから植え床とその先の板の位置が見える。 | (0, 1, 9) / (-9, 1, -2); 2/2 with second doorway | +149 m²; solo approach moved |
| O3-2 `o3_2` | 南の育苗床、北の乾いた高棚と係留路。筏で進む側と待ち受ける側の視線を渡し場へ向ける。 | (-2, 0, 11) / (-2, 2, -29); 2/2 with second doorway | +149 m²; solo approach moved |
| O3-3 `o3_3` | 高い作業路と動物の地面の通路が苗床で別れる。ひなのジャンプを使う段は温存し、見守る面を増やす。 | (-4, 0, 11) / (-9, 0, -10); 2/2 with second doorway | +149 m²; solo approach moved |
| O3-4 `o3_4` | 氷床の外側に長い畝と低い履替え所。真上と水側で止め石の見え方が違う。 | (-2, 1, 13) / (-9, 1, -15); 1/2 with second doorway | +147 m²; solo approach moved |
| O3-5 `o3_5` | 温室前庭から高床栽培の通路へ。氷、筏、最後の庭が高さ別の入口で見え、必要な板と全員集合を保つ。 | (-2, 1, 13) / (-9, 1, -23); 1/2 with second doorway | +197 m²; solo approach moved |

## The new arrival paths

Changed solo starts face the way into the original working bank; annex doorways have two small lights. The arrival route preserves the new spawn and uses only level, unobstructed ground. The existing coordinate-driven regression helper follows this real corridor on foot before its original puzzle waypoints. In the first CI run some fixtures aimed diagonally at an old object and hit an annex wall or walked over its edge; their original pickup, ability, clear and geometry assertions have not been removed or loosened.

## Verification and limits

- Godot 4.6.3 editor import and `godot --headless --path . --script res://tools/check_spatial_expansion.gd`: 228 definitions (57 × 1/2/3/4 seats), 0 issues, no playable scenes or input simulation.
- Baseline-to-expansion comparison of solo and four-seat definitions: all original occupied terrain and material samples preserved; checkpoint, co-op spawn, goal, block, animal, bell, mechanism and wind/water specs unchanged. Horizontal footprint grows by 96–274 m² per solo stage. The 55 moved arrivals are supported on authored approach ground. W1-1 keeps the concise teaching route and W3-3 keeps its split arrival.
- Repository-pinned `gdformat` and `gdlint` on the changed scripts. Existing CI and releases were not modified or manually dispatched.
- This is a geometry/route expansion, not a replacement of 57 puzzle logic sequences. Exact camera readability, the balance between direct and high routes, the subjective scale, and full solution reachability require human testing. No AI playthrough was done.

## 動物は広げた地形を行き先にしない（2026-12-22）

動物は、巣への道ができるまで「歩いて行ける中でいちばん高い所」へ向かう（8 マス以内）。広げた畑の小山や段が
おとりになり、7 ステージでジャンプを持つ動物が元の場所を離れていた。押し石の小道では、小山に乗ったひなから
巣が見えなくなり、戻れなくなった。広げた地形を `StageDef.annex` に覚え、動物が見る高さから除く
（`creature_heights`）。人はこれまでどおり歩ける。`SpatialSections` の地形は自動で入る。1 章のように
`MeadowLayouts` へ直接足すときは、高い所を `stage.annex([...])` に書く。確認は `test_creature_annex.gd`。
