# Rule Relay の検証用 CLI

Godot 4.6.3 標準版と Python 3.10 以降を使います。ソースのルートで初回だけ `godot --headless --import` を実行します。Godot の場所は `--godot` か環境変数 `GODOT` で指定できます。各実行は一時保存先で始まり、終了時に消えます。

```bash
python3 tools/relay.py catalog
python3 tools/relay.py tutorial --output tutorial.json
python3 tools/relay.py audit --output audit.json
python3 tools/relay.py run intro wait:190 hold:move_forward:20 tap:jump snap:walk expect:intro_jump_lend
python3 tools/relay.py inventory --output inventory.json
```

- `catalog` は新しい記録の島ごとに ID、名前、入れるかどうか、ロックの理由を返します。
- `tutorial` は最初の島を歩いてクリアします。照準の向きと入力を指定し、座標は書き換えません。問いかけ、貸し出し1回、台での上昇案内、着地、クリアの5項目を `checks` に返します。
- `audit` はタイトル、友だち、設定、地図、ロック中の島、最初の島、持ち物、ポーズの8画面と、入場の可否を確認します。地図を開く操作は直接呼び出し、選択と決定には入力イベントを使います。
- `run` は指定した操作ごとに画面、フォーカス、ゲーム中の位置、手持ち、対象、目的、メッセージなどを `history` に記録します。
- `inventory` はかばん126個、手元9個、うち貸出中4個で72フレーム計測します。開いた後にホバー、スクロール、再表示、持ち上げを繰り返し、パネルとホットバーのずれ、スクロールの巻き戻りを検出します。

標準出力は JSON 1件です。終了コード 0 は成功、1 は操作や検証の失敗、2 は起動・実行環境のエラーです。引数の書式エラーは標準エラーに表示します。

## 操作を組み立てる

| 手順 | 動作 |
|---|---|
| `room`、`settings`、`back` | 友だち画面の切替、タイトル設定を開く、設定を閉じる |
| `hub`、`intro` | 広場、最初の島から始める |
| `map:w1`、`pause` | 広場で地図を開く、ポーズの切替 |
| `tap:jump`、`hold:move_forward:30` | Godot の入力アクションを押す、指定フレーム保持する |
| `look:90:-15`、`wait:60` | 水平・垂直角を度で指定、指定フレーム待つ |
| `snap:walk`、`expect:intro_jump_lend` | 18フレーム後の状態を取得、現在の島の ID を検証 |
| `sandbox:島ID` | 検証専用の直接入場。通常の解放条件の検証には使わない |

## 画面を記録する

描画できる環境で、未作成の保存先を指定します。文字サイズは 0〜3、標準は 1 です。描画に時間がかかる場合は秒単位でタイムアウトを延ばせます。

```bash
python3 tools/relay.py audit --capture screens --scale 3 --timeout 600
python3 tools/relay.py inventory --capture frames --size 960x540
ffmpeg -framerate 12 -i frames/%03d.png -pix_fmt yuv420p inventory.mp4
```

シミュレーションは毎秒60フレーム固定です。上の動画は5倍スローです。位置は UI の論理座標で、`action_us` はそのフレームの操作処理時間、`frame_us` は計測点間の実時間です。画像保存やマシンの負荷があるため、実機の FPS の評価には使えません。
