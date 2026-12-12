# 試遊版リリース準備（2026-12-12）

- 確認日時: 2026年12月12日 22時18分46秒（JST、時刻取得時点）
- 目的: v0.4.0 のタグ CI 停止を解消し、#108 の新モデルを含む配布候補を準備する。
- 原因: v0.4.0 のタグが 1254968 を参照し、書き出し版は 0.3.2。既存 prerelease の ZIP は0件。
- 方針: 既存の公開タグを変更せず、未使用だった v0.4.1 を新しい試遊版の候補にする。ゲーム本体・CI の品質ゲートには手を加えない。
- 変更: export_presets.cfg の6項目、tools/test_release_version.py の期待値1行、docs/release-notes/v0.4.1.md、docs/TODO.md、本報告。v0.4.0 のノートは履歴として残す。
- 統合元: main 69acfcc（#108）と #109 の修正。#109 の旧 head ac807f2 の CI 48969134942 は成功済み。main の CI 48978337490 は確認時進行中。
- 確認: バージョン差分6行、テスト期待値1行であることを確認。統合後の実行検証は未完了。
- CI: gdformat / gdlint / import / static / unit・integration / smoke / Windows・macOS・Linux export。タグでは macOS の署名・公証と ZIP 検証も行う。
- 未解決: Tripo の生成時のプラン・モデル版・入力素材の権利・適用規約の確認、統合 CI、署名/公証、実機試遊。Tripo 公式規約（2026-11-13 更新、5.2.1/5.2.2）は無料生成物の公開利用と有料生成物の商用利用を規定するが、個別の生成条件と第三者権利は未確認。参照 https://www.tripo3d.ai/terms 。
- 次回: docs/how-to-test.md と docs/ai-usage.md を読み、CI 成功を確認してからマージ。タグ作成前に main で `python3 tools/release_version.py verify-tag v0.4.1`。ローカルでは `GODOT=/path/to/godot tools/check.sh --build --jobs=4`。公開タグと Release はこの作業で変更しない。
- rollback: マージ前は PR を閉じるか修正を戻す。公開後は既存タグの強制更新を避ける。

## 追記（2026年12月12日 22時22分39秒 JST）

- 本人が Tripo 素材の権利確認済みと報告し、追加後のマージを許可。配布の権利確認は本人申告として完了扱いにする。個別契約の独立検証は未実施。モデル版・プランの記録とコンテスト申告は引き続き提出前の Todo とする。
- docs/ai-usage.md と docs/TODO.md を更新。ゲームコード・エクスポート設定・CI に追加変更はない。
- 統合候補の CI 48979036257 は確認時進行中。今回の文書変更後の head についても CI 通過を確認してからマージする。
