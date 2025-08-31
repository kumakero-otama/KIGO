// 25-8-12 送られてきたmqttメッセージをサブスクライブして表示できる　⇐home_screenが代わりにやることに
// 25-8-12 受信したメッセージをYAMLファイルに記録する ⇐home_screenが代わりにやることに
// 25-8-12 YAMLファイルの内容を画面に表示する。

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'home_screen.dart';

class DebugScreen extends StatefulWidget {
  const DebugScreen({super.key});

  @override
  State<DebugScreen> createState() => _DebugScreenState();
}

class _DebugScreenState extends State<DebugScreen> {
  String _logContent = '読み込み中...';

  @override
  void initState() {
    super.initState();
    _loadLog();
  }

  Future<File> _getLogFile() async {
    final dir = await getApplicationDocumentsDirectory();
    final path = '${dir.path}/mqtt_log.yaml';
    return File(path);
  }

  Future<void> _loadLog() async {
    try {
      final file = await _getLogFile();
      if (await file.exists()) {
        final content = await file.readAsString();
        setState(() => _logContent = content.isEmpty ? '(空です)' : content);
      } else {
        setState(() => _logContent = 'ログファイルが存在しません');
      }
    } catch (e) {
      setState(() => _logContent = '読み込みエラー: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('デバッグ画面'),
        leading: IconButton( // ← 戻るボタン（ひとつ前＝ホームに戻る）
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton( // ← ホームへ遷移するボタン
            icon: const Icon(Icons.home),
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const HomeScreen()),
                (route) => false,
              );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadLog,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Text(
            _logContent,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 14),
          ),
        ),
      ),
    );
  }
}
