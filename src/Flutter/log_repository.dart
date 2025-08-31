// lib/services/log_repository.dart
//
// 目的：履歴の“永続化”一式（保存/読込/更新）
// 形式：YAML配列（各要素は下記スキーマ）
// - timestamp: "2025-08-14T02:26:00Z"   ← UTC ISO8601 文字列
//   event: "kourogi"                    ← “コードだけ”を保存（JSONは入れない）
//   status: "未読" / "既読"
//   setsumei: "夏の夜に…"
//   haiku: "蟋蟀ころころ…"
//   sakusha: "松尾芭蕉"
//
// 互換：昔のデータで event に JSON 丸ごとが入っている場合は読込時に救済。

import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:yaml/yaml.dart';

class LogRecord {
  final DateTime timestamp; // 端末ローカルに変換して使うのは画面側
  final String event;       // コード（例: kourogi）
  final String status;      // "未読" or "既読"
  final String setsumei;
  final String haiku;
  final String sakusha;     // ← 作者

  LogRecord({
    required this.timestamp,
    required this.event,
    required this.status,
    required this.setsumei,
    required this.haiku,
    required this.sakusha,
  });

  Map<String, dynamic> toMapUtc() => {
        'timestamp': timestamp.toUtc().toIso8601String(),
        'event': event,
        'status': status,
        'setsumei': setsumei,
        'haiku': haiku,
        'sakusha': sakusha,
      };

  // 後方互換もここで吸収
  static LogRecord fromMap(Map<dynamic, dynamic> m) {
    // timestamp（UTC文字列）→ DateTime
    final tsRaw = (m['timestamp'] ?? '').toString();
    final ts = DateTime.tryParse(tsRaw)?.toUtc() ?? DateTime.now().toUtc();

    // event が JSON 丸ごとの救済（古い保存形）
    String event = (m['event'] ?? '').toString();
    String setsumei = (m['setsumei'] ?? '').toString();
    String haiku = (m['haiku'] ?? '').toString();
    String sakusha = (m['sakusha'] ?? '').toString();

    if (event.trim().startsWith('{') && event.trim().endsWith('}')) {
      try {
        final obj = json.decode(event);
        if (obj is Map) {
          event = (obj['event'] ?? event).toString();
          if (setsumei.isEmpty && obj['setsumei'] != null) {
            setsumei = obj['setsumei'].toString();
          }
          if (haiku.isEmpty && obj['haiku'] != null) {
            haiku = obj['haiku'].toString();
          }
          if (sakusha.isEmpty && obj['sakusha'] != null) {
            sakusha = obj['sakusha'].toString();
          }
        }
      } catch (_) {
        // 失敗時はそのまま
      }
    }

    return LogRecord(
      timestamp: ts,
      event: event,
      status: (m['status'] ?? '').toString(),
      setsumei: setsumei,
      haiku: haiku,
      sakusha: sakusha,
    );
  }
}

class LogRepository {
  static const _fileName = 'mqtt_log.yaml';

  // ---- 基本IO ----
  static Future<File> _file() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/$_fileName');
  }

  // ---- 読み込み（全件）----
  static Future<List<LogRecord>> loadAll() async {
    try {
      final f = await _file();
      if (!await f.exists()) {
        debugPrint('📂 ログファイルなし');
        return [];
      }
      final text = await f.readAsString();
      if (text.trim().isEmpty) return [];

      final yaml = loadYaml(text);
      if (yaml is! YamlList) return [];

      final list = <LogRecord>[];
      for (final e in yaml) {
        if (e is YamlMap) {
          list.add(LogRecord.fromMap(Map<dynamic, dynamic>.from(e)));
        }
      }
      // 新しい順にしたい場合はここで並べ替え
      list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      debugPrint('📚 ログ読み込み: ${list.length} 件');
      return list;
    } catch (e) {
      debugPrint('⚠️ ログ読み込み失敗: $e');
      return [];
    }
  }

  // ---- 1件追記 ----
  static Future<void> append({
    required String event,       // コードだけ（例: kourogi）
    required String status,      // "未読"/"既読"
    required DateTime timestamp, // 受信時刻（UTC推奨）
    required String setsumei,
    required String haiku,
    required String sakusha,
  }) async {
    try {
      final f = await _file();
      if (!await f.exists()) {
        await f.create(recursive: true);
      }

      final rec = LogRecord(
        timestamp: timestamp.toUtc(),
        event: event,
        status: status,
        setsumei: setsumei,
        haiku: haiku,
        sakusha: sakusha,
      ).toMapUtc();

      // YAML配列として追記：既存が空なら先頭から、あれば末尾に追加
      if ((await f.length()) == 0) {
        final buf = StringBuffer()
          ..writeln('- timestamp: "${rec['timestamp']}"')
          ..writeln('  event: "${_esc(rec['event'])}"')
          ..writeln('  status: "${_esc(rec['status'])}"')
          ..writeln('  setsumei: "${_esc(rec['setsumei'])}"')
          ..writeln('  haiku: "${_esc(rec['haiku'])}"')
          ..writeln('  sakusha: "${_esc(rec['sakusha'])}"');
        await f.writeAsString(buf.toString(), mode: FileMode.write);
      } else {
        final buf = StringBuffer()
          ..writeln()
          ..writeln('- timestamp: "${rec['timestamp']}"')
          ..writeln('  event: "${_esc(rec['event'])}"')
          ..writeln('  status: "${_esc(rec['status'])}"')
          ..writeln('  setsumei: "${_esc(rec['setsumei'])}"')
          ..writeln('  haiku: "${_esc(rec['haiku'])}"')
          ..writeln('  sakusha: "${_esc(rec['sakusha'])}"');
        await f.writeAsString(buf.toString(), mode: FileMode.append);
      }
      debugPrint('📝 ログ追記: ${f.path}');
    } catch (e) {
      debugPrint('⚠️ ログ書き込み失敗: $e');
    }
  }

  // ---- 既読化（timestamp一致で更新）----
  static Future<void> updateStatusByTimestamp({
    required DateTime timestampUtc, // 比較はUTCで
    required String newStatus,
  }) async {
    try {
      final list = await loadAll();
      bool changed = false;
      for (var i = 0; i < list.length; i++) {
        if (list[i].timestamp.toUtc() == timestampUtc.toUtc()) {
          list[i] = LogRecord(
            timestamp: list[i].timestamp,
            event: list[i].event,
            status: newStatus,               // ← 更新
            setsumei: list[i].setsumei,
            haiku: list[i].haiku,
            sakusha: list[i].sakusha,        // ← 作者を保持
          );
          changed = true;
          break;
        }
      }
      if (changed) {
        await _overwriteAll(list);
      }
    } catch (e) {
      debugPrint('⚠️ 既読化失敗: $e');
    }
  }

  // ---- 全消し ----
  static Future<void> clearAll() async {
    try {
      final f = await _file();
      if (await f.exists()) {
        await f.writeAsString('', mode: FileMode.write);
      }
    } catch (e) {
      debugPrint('⚠️ クリア失敗: $e');
    }
  }

  // ---- 内部：全件書き換え ----
  static Future<void> _overwriteAll(List<LogRecord> list) async {
    final f = await _file();
    final buf = StringBuffer();
    for (var i = 0; i < list.length; i++) {
      final rec = list[i].toMapUtc();
      if (i > 0) buf.writeln();
      buf.writeln('- timestamp: "${rec['timestamp']}"');
      buf.writeln('  event: "${_esc(rec['event'])}"');
      buf.writeln('  status: "${_esc(rec['status'])}"');
      buf.writeln('  setsumei: "${_esc(rec['setsumei'])}"');
      buf.writeln('  haiku: "${_esc(rec['haiku'])}"');
      buf.writeln('  sakusha: "${_esc(rec['sakusha'])}"');
    }
    await f.writeAsString(buf.toString(), mode: FileMode.write);
  }

  static String _esc(Object? s) =>
      s.toString().replaceAll(r'\', r'\\').replaceAll('"', r'\"');
}
