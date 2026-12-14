# 試遊版の非公開配布

通常のCIはLinuxで品質チェックを行い、実行用ZIPを公開リポジトリのActionsやReleasesへ置きません。試遊版はソース側の `Actions → Private Playtest Release → Run workflow` から、`main` を選んでバージョン（例 `v0.5.3`）を入力して作成します。ソース側でタグを作る必要はありません。同じ `main` のコミットで通常のCI（push）が成功してから実行してください。配布では同じテスト一式を再実行しません。

## 初回だけの設定

1. 配布先 `naki0227/rule-relay-builds` の可視性は **Private** のままにし、アクセスはチームと個別に選んだテスターに限定します。
2. [Fine-grained personal access token](https://github.com/settings/personal-access-tokens/new) を作成します。Resource owner は `naki0227`、Repository access は **Only select repositories → rule-relay-builds**、Repository permissions は **Contents: Read and write** にします。期限は運用に合わせて設定し、切れたら差し替えてください。
3. ソース側の `Settings → Environments → private-playtest` で実行可能なブランチを `main` のみに制限します。その環境の **Secret** に `RULE_RELAY_RELEASE_TOKEN` を登録します。トークンをチャットやGitに貼らないでください。macOSの署名・公証は既存のSecretsを継続して使います。

同じバージョンの配布済みReleaseは上書きしません。Windows・macOSの起動、macOSの署名・公証、3 OSのZIP検証が成功したときだけ配布用Releaseを作ります。途中のファイルは配布先のprivate下書きに置き、成功時に削除します。失敗した場合は確認後に `rr-stage-…` 下書きを配布先から削除できます。

この変更は過去のReleaseやActions成果物を取り下げません。ソースを公開に戻す前に、過去の実行ファイルが残っていないことを別途確認してください。
