import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

import 'debug_screen.dart';
import 'history_screen.dart';
import 'settings_screen.dart';
import '../services/log_repository.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final MqttServerClient client =
      MqttServerClient('10.0.2.2', 'flutter_client');

  String receivedMessage = 'まだメッセージはありません';
  bool _connected = false;

  @override
  void initState() {
    super.initState();
    _setupMqttClient();
  }

  Future<void> _setupMqttClient() async {
    client.logging(on: true);
    client.keepAlivePeriod = 20;
    client.onConnected = _onConnected;
    client.onDisconnected = _onDisconnected;
    try {
      await client.connect();
    } catch (e) {
      debugPrint('❌ 接続エラー: $e');
      _onDisconnected();
    }
  }

  void _onConnected() {
    setState(() => _connected = true);

    client.subscribe('to-KIGO', MqttQos.atMostOnce);
    client.updates?.listen((events) async {
      if (events == null || events.isEmpty) return;

      final msg = events.first.payload as MqttPublishMessage;
      final payloadStr =
          MqttPublishPayload.bytesToStringAsString(msg.payload.message);

      setState(() => receivedMessage = payloadStr);

      // --- JSONをパースして必要な項目を抽出 ---
      String eventVal = payloadStr; // 非JSONならそのまま保存
      String setsumeiVal = '';
      String haikuVal = '';
      String sakushaVal = '';
      try {
        final parsed = json.decode(payloadStr);
        if (parsed is Map) {
          if (parsed['event'] is String) eventVal = parsed['event'];
          if (parsed['setsumei'] is String) setsumeiVal = parsed['setsumei'];
          if (parsed['haiku'] is String) haikuVal = parsed['haiku'];
          if (parsed['sakusha'] is String) sakushaVal = parsed['sakusha'];
        }
      } catch (_) {
        // JSONでなければ eventVal のみ使用
      }

      debugPrint('📝 保存直前 haiku="$haikuVal", sakusha="$sakushaVal"');

      // --- ログ保存（作者も必ず渡す）---
      await LogRepository.append(
        event: eventVal,
        status: '未読',
        timestamp: DateTime.now().toUtc(),
        setsumei: setsumeiVal,
        haiku: haikuVal,
        sakusha: sakushaVal, // ★ ここが重要
      );
    });
  }

  void _onDisconnected() {
    setState(() => _connected = false);
  }

  @override
  void dispose() {
    client.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ホーム'),
        actions: [
          IconButton(
            tooltip: '設定',
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Icon(
                  _connected ? Icons.link : Icons.link_off,
                  color: _connected ? Colors.green : Colors.redAccent,
                ),
                const SizedBox(width: 8),
                Text(_connected ? '接続中' : '未接続'),
              ],
            ),
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.black12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(receivedMessage),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.bug_report),
                label: const Text('デバッグ画面'),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const DebugScreen()),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.history),
                label: const Text('履歴を見る'),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const HistoryScreen()),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
