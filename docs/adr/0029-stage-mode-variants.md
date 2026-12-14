# ADR 0029（提案）: ソロ・マルチ専用ステージ配置と共通ランタイム

- 状態: 設計ドラフト（2026-12-15）。本人が承認したのはモード別設計の方向性。以下の具体的な実装方式・記録・人数変更の扱いは提案であり未実装。
- 背景: 57面の旧共通配置では、協力が能力の集約や手分けによるソロ攻略の短縮に偏る。本人はベースを共有しても攻略設計は完全に分けたいと判断した。
- 関連: [ADR 0007](0007-party-lifecycle.md)、[0008](0008-progress-and-rewards.md)、[0010](0010-party-director-runtime.md)、[0011](0011-stage-ladder-and-open-islands.md)、[0013](0013-overworld-and-campaign.md)、[0019](0019-creature-partial-path.md)、[全57面](../stage-redesign/README.md)。

## 比較

| 案 | 利点 | 欠点 |
| --- | --- | --- |
| 現行の同一配置＋人数別helpers | 変更最小 | 協力独自の地形・役割を作れない |
| 114個の独立ID・定義・進行 | 完全な自由度 | 報酬・セーブ・ハブ・物理・素材の重複 |
| 57の共通ID＋ソロ/マルチの専用StageDefを組立て（推奨） | 進行と実行系を維持し攻略を分離、テスト可能 | 2系統の設計・試遊、同期とリセットの境界が必要 |

## 推奨する責務分離

- キャンペーンは既存stage_id、表示名、ハブ枠、報酬をそのまま使用。世界観・モデル・地形の骨格と共通の部品関数を共有する。データの可変インスタンスは共有しない。
- 仮API: StageCatalog.by_id(stage_id, variant_context)。variant_context は型付きの mode（SOLO / MULTI）と layout_revision、開始人数など、レイアウト生成に必要な値のみを持つ。旧1引数の呼出しは移行中ソロ互換または明示legacyとして扱う候補。正確な互換APIは全呼出しとテストを確認して決める。all_stages は57枠のメタ情報を返す既存契約を崩さない。
- 各builderは新しいStageDefを組み立てる共通関数＋solo/multi固有関数。経路の差が大きければ個別builderを用意する。巨大な条件分岐や汎用パッチDSL・114個のシーン複製は避ける。全57面を一度に移行せず代表面で責務を確かめる。
- モード別にterrain_boxes、fixed_cells、操作可能セル（現行StageWorld.INLAYSはstage_idで参照しており、モード差分に対応するなら定義側へ段階的に移す必要がある）、spawn_points、blocks、creatures、bells、mechanisms、nature、loadouts、helpers、clear_condition、checkpoints、return_pads、hint_spots、target_minutesを決める。地形操作は現行の制約と受け入れた技に従う。
- RuleLedger、StageLoadout、StageWorld、ClearCondition、PartyDirector、物理、動物AIの意味は共通。モード専用クリア条件も原則既存の位置・状態・鐘の条件で構成する。操作履歴、固定職、スタック上限、対人禁止付与の既定値変更は導入しない。

## セッション・同期・復元

- ホストがステージ入場時の正式参加予定人数をもとにvariantを決める（1人SOLO、2〜4人MULTIを第一候補）。ローカル人数だけでクライアントが推測しない。モード選択UI・オンライン部屋で1人のときの選択は未決。
- PartyDirector.enter_stage → _build → _def_for の境界で決定したvariantを伝える。_enter RPC、再入室、ホスト移譲の状態にvariantとrevisionを含める。全端末で同じ定義・entity keyと順番・同じチェックポイント集合を生成する。旧通信バージョンとの不一致は明示して拒否する設計候補。
- 開始したrunのレイアウトは固定。死亡・退出・切断・再接続・待機観戦・蘇生で地形を差し替えない。全員リセットは同じvariantのsnapshotへ戻す。helpersの再配置は既存の全員リセット時だけの規則を維持。
- 2〜4人の変化で地形を変えず、追加参加者の配置と有限能力の補助だけを再計算する。単独になってMULTIの標準解が成立しない時はハブへ戻る/開始地点からソロとして新runを選べる候補。SOLO中の新規入室者は待機し、モード切替を伴う合流は全員に明示してステージ開始から再構築する候補。途中CPから別variantへ復元しない。既存ADR 0007の待機合流とリセットの境界は実装前に本人と確認する。
- CP/WorldSnapshot/loadoutの復元にvariant照合を追加する候補。取り違えは復元せずエラーとする。報酬資格、死亡観戦、切断時の再配達、stage_run_id/player_keyによる冪等性は変更しない。

## 進行・記録（未決）

- 既存ステージIDと初回報酬・ハブ開放を共有し、二重初回報酬は発生させない案を推奨。旧セーブを壊さない。
- ソロとマルチで地形・時間が異なるため記録の比較は分離を推奨。旧ベストはlegacy記録として保持、人数とvariantの新記録は別途互換マイグレーションを設計する。両モードの完了バッジ・再挑戦UI・報酬を増やすかは未承認。既存記録を上書きしない。

## 品質ゲートと見直し条件

- 実装前にStageCatalog/StageDef/PartyDirector/StageLoadout/WorldSnapshot/PlayerProgress、既存CI・回帰テストを調査。CI整備と機能実装は分離。
- 代表W1-1/W2-3/W4-4/W5-4/O3-2でソロ・2人・3人・4人の標準解、別解、各役の最初の操作、最後の人、能力収支、死亡/復活、再接続、ホスト移譲、CP復元、旧セーブと報酬冪等性を確認。
- 純粋な定義テストで全57×各variantの一意key・必要能力・目的・spawn・CP・接続参照・決定的な生成を確認。物理とルートは結合テスト＋人の試遊。人数別の解が成立しない・配置の重複が大きい・同期が複雑化する場合は設計を見直す。
- 追加依存なし。Godot/GDScriptと既存のCIを維持。コード変更は本PRの対象外。
