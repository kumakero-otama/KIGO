import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:yaml/yaml.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

import 'home_screen.dart';
import 'details_screen.dart';
import '../services/log_repository.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final MqttServerClient _client =
      MqttServerClient('10.0.2.2', 'history_screen_client');
  final String _topic = 'to-KIGO';

  bool _connected = false;
  bool _clearing = false; // 削除中フラグ（連打防止）
  final List<LogRecord> _items = [];
  Map<String, String> _kigoMap = {};

  @override
  void initState() {
    super.initState();
    _loadKigoMap();
    _loadFromFile();
    _setupAndConnect();
  }

  // 季語マップ読み込み（任意）
  Future<void> _loadKigoMap() async {
    try {
      final text = await rootBundle.loadString('assets/kigo_map.yaml');
      final doc = loadYaml(text);
      if (doc is YamlMap) {
        final map = <String, String>{};
        for (final e in doc.entries) {
          map[e.key.toString().trim()] = e.value.toString().trim();
        }
        if (mounted) setState(() => _kigoMap = map);
      }
    } catch (e) {
      debugPrint('⚠️ kigo_map 読み込み失敗: $e');
    }
  }

  // ファイルから全件復元
  Future<void> _loadFromFile() async {
    final list = await LogRepository.loadAll();
    if (!mounted) return;
    setState(() {
      _items
        ..clear()
        ..addAll(list);
    });
  }

  // MQTT 接続
  Future<void> _setupAndConnect() async {
    _client.logging(on: true);
    _client.keepAlivePeriod = 20;
    _client.onConnected = _onConnected;
    _client.onDisconnected = _onDisconnected;
    try {
      await _client.connect();
    } catch (_) {
      _onDisconnected();
    }
  }

  void _onConnected() {
    if (!mounted) return;
    setState(() => _connected = true);
    _client.subscribe(_topic, MqttQos.atMostOnce);

    _client.updates?.listen((events) async {
      if (events == null || events.isEmpty) return;
      final rec = events.first.payload as MqttPublishMessage;
      final payload =
          MqttPublishPayload.bytesToStringAsString(rec.payload.message);

      // JSON → 必要項目を抽出（無ければ空/そのまま）
      String eventCode = payload;
      String setsumei = '';
      String haiku = '';
      String sakusha = '';
      try {
        final obj = json.decode(payload);
        if (obj is Map) {
          if (obj['event'] is String) eventCode = obj['event'];
          if (obj['setsumei'] is String) setsumei = obj['setsumei'];
          if (obj['haiku'] is String) haiku = obj['haiku'];
          if (obj['sakusha'] is String) sakusha = obj['sakusha'];
        }
      } catch (_) {
        // プレーンでもOK
      }

      final now = DateTime.now();
      final record = LogRecord(
        timestamp: now,
        event: eventCode,
        status: '未読',
        setsumei: setsumei,
        haiku: haiku,
        sakusha: sakusha,
      );

      // 先に保存
      await LogRepository.append(
        event: eventCode,
        status: '未読',
        timestamp: now.toUtc(),
        setsumei: setsumei,
        haiku: haiku,
        sakusha: sakusha,
      );

      // 画面にも即反映
      if (mounted) {
        setState(() {
          _items.insert(0, record);
        });
      }
    });
  }

  void _onDisconnected() {
    if (!mounted) return;
    setState(() => _connected = false);
  }

  @override
  void dispose() {
    _client.disconnect();
    super.dispose();
  }

  Future<void> _reconnect() async {
    try {
      _client.disconnect();
    } catch (_) {}
    await _setupAndConnect();
  }

  // 全消去処理（確認ダイアログ付き）
  Future<void> _confirmAndClearAll() async {
    if (_clearing) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('すべて削除しますか？'),
        content: const Text('履歴ログを完全に削除します。元に戻せません。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('キャンセル')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('削除する'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _clearing = true);
    try {
      await LogRepository.clearAll();     // ファイルを空に
      if (mounted) setState(() => _items.clear());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('履歴を削除しました')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('削除に失敗しました: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _clearing = false);
    }
  }

  // 表示ユーティリティ
  String _fmt(DateTime d) {
    final l = d.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${l.year}/${two(l.month)}/${two(l.day)}-${two(l.hour)}:${two(l.minute)}';
  }

  String _toKigo(String code) => _kigoMap[code] ?? code;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('履歴'),
        leading: IconButton(
          tooltip: '戻る',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          // ゴミ箱（全消去）
          IconButton(
            tooltip: '履歴をすべて削除',
            onPressed: _clearing ? null : _confirmAndClearAll,
            icon: _clearing
                ? const SizedBox(
                    width: 20, height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.delete),
          ),
          IconButton(
            tooltip: 'ホーム',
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
      body: Column(
        children: [
          // 接続表示・再接続
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: Row(
              children: [
                Icon(
                  _connected ? Icons.wifi : Icons.wifi_off,
                  color: _connected ? Colors.green : Colors.redAccent,
                ),
                const SizedBox(width: 8),
                Text(_connected ? '接続中 ($_topic)' : '未接続'),
                const Spacer(),
                TextButton.icon(
                  onPressed: _reconnect,
                  icon: const Icon(Icons.refresh),
                  label: const Text('再接続'),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // 一覧
          Expanded(
            child: _items.isEmpty
                ? const Center(
                    child: Text('受信待ち…', style: TextStyle(color: Colors.black54)),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: _items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final r = _items[index];
                      final displayEvent = _toKigo(r.event);
                      return InkWell(
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => DetailsScreen(record: r),
                            ),
                          );
                          // 既読反映のため再読込
                          _loadFromFile();
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Stack(
                          children: [
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.black12),
                                borderRadius: BorderRadius.circular(10),
                                color: const Color(0xFFF8F8F8),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _fmt(r.timestamp),
                                    style: const TextStyle(
                                        fontSize: 12, color: Colors.black54),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '$displayEvent を検出',
                                    style: const TextStyle(fontSize: 16),
                                  ),
                                  // ★ 俳句・作者のプレビューは出さない（details_screen でのみ表示）
                                ],
                              ),
                            ),
                            Positioned(
                              right: 8,
                              top: 6,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.black87,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  r.status,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
