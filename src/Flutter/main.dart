// 25-8-12 main_dart_bak3.dartは、ページごとにファイルを分けるようにしたときのエントリーポイント
// 25-8-14 history_screen_bak8.dartは、details_screenにhaikuとsetsumeiの値が出ないバグをなくすためのファイル
// 25-8-14 home_screen_bak4.dartは、details_screenにhaikuとsetsumeiの値が出ないバグをなくすためのファイル
// 25-8-14 details_screen_bak4.dartは、details_screenにhaikuとsetsumeiの値が出ないバグをなくすためのファイル
// 25-8-14 log_repository_bak2.dartは、history_screenを再度開いたらメッセージが消えるバグをなくすファイル
// 25-8-15 details_screen_bak5.dartは、details_screenでevent名ではなく季語名で表示するためのコード
// 25-8-15 history_screen_bak9.dartは、縦書き横スクロールになったhistory_screen
// 25-8-16 history_screen_bak9.dartに実装しようとしていた縦書き横スクロールをいったん後回しにした（あきらめた）。
// 25-8-16 history_screen_bak9.dartは、history_screenの履歴を全部消せるゴミ箱ボタンを追加するためのもの。
// 25-8-16 history_screen_bak10.dartは、Textpainterを使ってhistory_screenを縦書きにするためのコード。
// 25-8-16 widgets_vertical_text.dartは、TextPainterを使ってアプリを縦書き表示するためのコード
// 25-8-25 detect_toggle_screen.dartは、季語名とON/OFFのドロップダウンリスト、適用ボタンというUIだけがある画面
// 25-8-25 settings_screen_bak2.dartは、「検出ON/OFF」「検出頻度の設定」「振動ボリューム調整」ボタンがあり、押したらそれぞれのページに行ける。
// 25-8-25 detect_frequency_screen_bak1.dartは、指定した季語名の検出頻度を設定できそうなUIだけあるスクリーン
// 25-8-25 vibration_volume_screen_bak1.dartは、振動のボリューム調節できそうなスライダーがあるだけのスクリーン
// 25-8-26 details_screen_bak6は、俳句を一行の縦書きで表示するスクリーン
// 25-8-26 datails_screen_bak7は、俳句を三行に分けて表示するスクリーン
// 25-8-26 details_screen_bak8は、bak5から進化させた、横書きで最初に俳句が出て、三行に表示できるようにしたバージョン
// 25-8-26 details_screen_bak9は、作者を表示させるためのコード
// 25-8-26 history_screen_bak12は、詳細画面に作者を表示させるためのコード
// 25-8-26 home_screen_bak5は、詳細画面に作者を表示させるためのコード
// 25-8-26 details_screen_bak10は、詳細画面を縦書き表示させるためのプログラム
// 25-8-26 vertical_text.dartは、詳細画面のレイアウトを整え、きちんと縦書き表示させるためのコード
// 25-8-30 setting_screen_bak3は、detect_toggle_screen.dartとdetect_frequency_screen.dartとvibration_volume_screen.dartを一つにまとめたコード。
// 25-8-30 details_screen_bak11は、俳句を三行に区切り、位置を少し変えたコード

import 'package:flutter/material.dart';
import 'screens/logo_screen.dart';

void main() {
  runApp(const KigoApp());
}

class KigoApp extends StatelessWidget {
  const KigoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KIGO MQTT',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          titleTextStyle: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
          iconTheme: IconThemeData(color: Colors.white),
        ),
      ),
      home: const LogoScreen(),
    );
  }
}
