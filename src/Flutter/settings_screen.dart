// lib/screens/settings_screen.dart
import 'package:flutter/material.dart';
import 'home_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // ─── 共通で使う選択肢 ───────────────────────────────────────────────
  final List<String> _kigoList = const [
    '猫','鳥','犬吠ゆ','雨蛙','風鈴','花火','蟋蟀（こおろぎ）',
    '山鳩','夕立','初雀','雷鳴','虫時雨','蜜蜂','蝉',
  ];
  final List<String> _toggleList = const ['ON','OFF'];
  final List<String> _frequencyList = const ['0.5秒','1分','10分','1時間','6時間','1日'];

  // ─── 状態（ON/OFF） ────────────────────────────────────────────────
  String? _selectedKigoToggle;
  String _selectedToggle = 'OFF';

  // ─── 状態（頻度） ──────────────────────────────────────────────────
  String? _selectedKigoFreq;
  String _selectedFrequency = '1時間';

  // ─── 状態（振動ボリューム） ───────────────────────────────────────
  double _volume = 0.5;

  // 小さめドロップダウン（横幅いっぱいにしない → “文章の中の部品”っぽく）
  Widget _miniDropdown<T>({
    required T? value,
    required List<T> items,
    required void Function(T?) onChanged,
    String? hint,
  }) {
    return DropdownButtonHideUnderline(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.black26),
          borderRadius: BorderRadius.circular(8),
          color: Colors.white,
        ),
        child: DropdownButton<T>(
          value: value,
          isExpanded: false,
          hint: hint != null ? Text(hint) : null,
          items: items
              .map((e) => DropdownMenuItem<T>(value: e, child: Text('$e')))
              .toList(),
          onChanged: onChanged,
          borderRadius: BorderRadius.circular(10),
          icon: const Icon(Icons.arrow_drop_down),
        ),
      ),
    );
  }

  // 共通カード枠
  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.black38),
        borderRadius: BorderRadius.circular(8),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('設定'),
        leading: IconButton(
          tooltip: '戻る',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            // ── ① 検出ON/OFF ───────────────────────────────────────
            _card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _miniDropdown<String>(
                        value: _selectedKigoToggle,
                        items: _kigoList,
                        hint: '季語名',
                        onChanged: (v) => setState(() => _selectedKigoToggle = v),
                      ),
                      const Text('の検出を'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _miniDropdown<String>(
                        value: _selectedToggle,
                        items: _toggleList,
                        onChanged: (v) => setState(() => _selectedToggle = v ?? 'OFF'),
                      ),
                      const Text('にする'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton(
                      onPressed: () {
                        final name = _selectedKigoToggle ?? '（未選択）';
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('「$name」を $_selectedToggle に設定しました')),
                        );
                        // TODO: 実処理に接続するならここで保存/Publish
                      },
                      child: const Text('適用'),
                    ),
                  ),
                ],
              ),
            ),

            // ── ② 検出頻度の設定 ───────────────────────────────────
            _card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _miniDropdown<String>(
                        value: _selectedKigoFreq,
                        items: _kigoList,
                        hint: '季語名',
                        onChanged: (v) => setState(() => _selectedKigoFreq = v),
                      ),
                      const Text('の検出頻度を'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _miniDropdown<String>(
                        value: _selectedFrequency,
                        items: _frequencyList,
                        onChanged: (v) =>
                            setState(() => _selectedFrequency = v ?? '1時間'),
                      ),
                      const Text('に1回にする'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton(
                      onPressed: () {
                        final name = _selectedKigoFreq ?? '（未選択）';
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('「$name」の頻度を $_selectedFrequency に設定しました')),
                        );
                        // TODO: 実処理に接続するならここで保存/Publish
                      },
                      child: const Text('適用'),
                    ),
                  ),
                ],
              ),
            ),

            // ── ③ 振動ボリューム ──────────────────────────────────
            _card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '振動の強さを調整してください',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      const Text('－', style: TextStyle(fontSize: 18)),
                      Expanded(
                        child: Slider(
                          value: _volume,
                          min: 0.0,
                          max: 1.0,
                          divisions: 10,
                          label: '${(_volume * 100).round()}',
                          onChanged: (v) => setState(() => _volume = v),
                        ),
                      ),
                      const Text('＋', style: TextStyle(fontSize: 18)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('ボリュームを ${(_volume * 100).round()}% に設定しました')),
                        );
                        // TODO: 実処理に接続するならここで保存/Publish
                      },
                      child: const Text('適用'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
