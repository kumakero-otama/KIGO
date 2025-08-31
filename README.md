# リポジトリの説明
このリポジトリは、KIGOのソースコードの公開用リポジトリです。
プロジェクト管理用のリポジトリは制作中のため未公開です。

# コード説明
## src/server/flows.json
仮サーバのNode-REDのフローです。クラス名と説明文の対応表などのマスタデータ読み込みや、Raspberry Piからの推論結果を受け取って、特定の音響イベントの時にだけアプリに通知を送る処理などをやっています。

## src/flutter/debug_screen.dart
Raspberry Piから送られてきたデータをJSON形式のまま表示させる、デバグ用画面です。

## src/flutter/details_screen.dart
通知の詳細画面です。検出日時、聞こえてきた環境音に対応する季語の名前、その季語の俳句と作者、説明文が縦書きと横書きで表示されます。

## src/flutter/history_screen.dart
今までの通知の履歴一覧画面です。検出した季語名と検出日時が表示されていて、カードをクリックすると詳細画面（details_screen）に遷移するようになっています。

## src/flutter/home_screen.dart
アプリのホーム画面です。設定画面（setting_screen）、デバグ画面（debug_screen）、履歴画面（history_screen）に遷移するボタンがあります。

## src/flutter/log_repository.dart
推論結果のログファイルを読み込んだり保存したりするためのプログラムです。

## src/flutter/logo_screen.dart
アプリを起動したときに最初に表示されるロゴ画面です。画面のどこかをクリックするとホーム画面（home_screen）に遷移します。

## src/flutter/main.dart
アプリのエントリーポイントです。

## src/flutter/setting_screen.dart
システムの設定画面です。今のところ、イベントの通知頻度設定と通知のON/OFF設定、振動デバイスのボリューム調節の3つができます。

## src/flutter/vertical_text.dart
詳細画面（details_screen）などを縦書きで表示するためのウィジェットのプログラムです。

## src/Raspberry_Pi/realtime_inference.py
Raspberry Pi 5の中で、PANNs-CNN14というSEDモデルを使ってリアルタイム推論するためのプログラムです。マイクからの音を推論し、クラス分類してその結果をアプリへMQTT通知します。

## src/Raspberry_Pi/sound_asshuku.py
振動スピーカ用に、マイクから拾った20Hz-20kHzの音を0-200Hzの音にマッピングするフィルタです。