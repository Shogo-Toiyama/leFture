# Learning Galaxy の Web 検証

実際の Web コンポーネントとフックを Chrome で実行し、SSE と RPC の応答には合成データを使った。モデル API 呼び出し、消費トークン、モデル利用料はいずれも 0。実際の Supabase に対しては、星の列と集計 RPC が存在するかをサービスキーで読み取り専用で確認した。

- [変更前](results/20261129_105831_baseline.json)では最初のエフェクトが 0×0 で描画エラーになり、別の会話に切り替えた後も前の星イベントが有効だった。
- [変更後](results/20261129_110311_web_smoke.json)では両テーマの Canvas に描画され、古いイベントが切り替え先に影響しなかった。次の送信中に前のストリームが終了する場合、SSE 受信なしで保存済みの数を再表示する場合、重複イベント、集計の応答順の逆転、アカウントの切り替えも確認した。
- 獲得 0 個の銀河の Canvas は、同じブラウザー・フレーム時刻の旧版とピクセルが一致した。獲得 1 個、540 個、18,000 個はそれぞれ別の描画になった。Web の描画上限は中心 2,000 粒、腕 10,000 粒。集計値そのものには上限を設けていない。
- 900×300 px のヘッドレス Chrome で、20 フレーム分の描画と 1 px の読み戻しを計測した。p95 は獲得 0 個で 9.3 ms、540 個で 7.3 ms、18,000 個で 15.1 ms。端末上の FPS やネットワークの待ち時間はこの計測に含まれない。
- [Supabase の確認結果](results/20261129_110322_schema.json)は列、RPC ともに HTTP 200。本人の JWT を使った呼び出しとモバイル実機での表示は未確認。

リポジトリのルートから `node contents_generation/test_codes/learning_galaxy_web_smoke/build.mjs` でバンドルし、`node contents_generation/test_codes/learning_galaxy_web_smoke/run_browser.mjs` で実行する。Chrome の場所は `CHROME_BIN` で指定できる。比較用の旧版 Canvas は Git の `59e44a5` から取得する。
