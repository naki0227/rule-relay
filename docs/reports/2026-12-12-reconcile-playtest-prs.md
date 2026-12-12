# 旧 PR #100〜102 の統合準備

- 確認日時: 2026年12月12日 22時30分43秒（JST）
- 目的: 旧 PR の未反映修正を main 69acfcc（#108）に合わせ、後続実装を巻き戻さない。
- #100: 信号で初期配置された能力の回収不可、空中操作、方式キー、手伝い役の説明、F の優先を移植。WorldInteract と RuleToken に責務を集約。現行の洞くつは自動入場のため旧ポータル専用テストは置換し、台座の F を結合テストで確認する。
- #101: 当時の設計書と見本を履歴として取り込み。後続 ADR 0024〜0027 を優先する旨を追加。#100 の ADR は番号重複回避で 0028 に改番。
- #102: WorldTheme のコードを再導入しない。#103 と #105 の Biome / BiomeStyle / BiomeScenery が既に同じ責務を持つ。W2 の砂漠など現行仕様を維持。火山・落下・起伏・局所視界などは Todo に残す。
- 変更: src/game・src/rules・src/stages・src/ui の #100 差分、対応テスト、docs/adr/0028-playtest-1201-fixes.md、docs/world-variety-plan.md と関連資料、Todo・試遊手順・要件表・本報告。旧 #100 の撮影ツールは現行ポータル前提を避けるため未移植。
- 検証: 旧 #100〜102 の CI 成功を確認。最新 main の各対象ハンクを照合。旧ポータルのハンクのみ現行方式へ読み替え。新しい CI、Godot 実機テストは未確認（この環境で GitHub への直接接続・Godot 実行不可）。
- CI: gdformat、gdlint、import/static、unit/integration、3 OS export、起動確認。実行結果を確認してからマージする。
- 次回: docs/TODO.md、docs/adr/0028-playtest-1201-fixes.md、docs/world-variety-plan.md を読む。GODOT=/path/to/godot tools/check.sh --build --jobs=4。特に既存信号解法・空中移動・マルチプレイを確認。#109 は統合後の main を含めて再確認する。
- rollback: 未マージなら PR を閉じる。マージ後は変更を revert して CI 再検証。タグは変更しない。

## CI の追記

- 48980211868: 2026-12-12 22:32 JST、gdformat で新規回帰テスト1ファイルが整形不一致（385ファイルは変更不要）。テスト・ビルドは未到達。接続用ラムダを短くして既存の一行書式に合わせ、再検証する。
- 48980352052: 22:34 JST、同じ gdformat エラー。新規テスト直前のトップレベル関数間の空行が1行不足していたため、既存の2空行書式に修正。ローカルに gdtoolkit がないため、CI で再確認する。
- 48980568587: 成功（整形・lint・静的検査・テスト・Windows/macOS/Linux export・Windows/macOS 起動確認）。本人の許可を受けて #100 を 2026-12-12 に squash merge（main 9c1adf8）。タグ専用の署名・公証・公開は未実施。
- #101 の設計は #100 に履歴として収録済み。#102 の旧コードは後続実装で置換済み。両 PR を重ねず整理する。
