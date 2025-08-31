// lib/screens/details_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:yaml/yaml.dart';

import '../services/log_repository.dart';
import '../widgets/vertical_text.dart';

class DetailsScreen extends StatefulWidget {
  final LogRecord record;

  const DetailsScreen({super.key, required this.record});

  @override
  State<DetailsScreen> createState() => _DetailsScreenState();
}

class _DetailsScreenState extends State<DetailsScreen> {
  Map<String, String> _kigoMap = {};

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (widget.record.status != '既読') {
        await LogRepository.updateStatusByTimestamp(
          timestampUtc: widget.record.timestamp.toUtc(),
          newStatus: '既読',
        );
      }
    });

    _loadKigoMap();
  }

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
    } catch (_) {}
  }

  String _fmt(DateTime d) {
    final l = d.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${l.year}/${two(l.month)}/${two(l.day)}-${two(l.hour)}:${two(l.minute)}';
  }

  String _toKigo(String code) => _kigoMap[code] ?? code;

  (String kami5, String naka7, String shimo5) _split575(String src) {
    final parts = src.split(' ');
    final s0 = parts.isNotEmpty ? parts[0] : '';
    final s1 = parts.length > 1 ? parts[1] : '';
    final s2 = parts.length > 2 ? parts[2] : '';
    return (s0, s1, s2);
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.record;
    final displayEvent = _toKigo(r.event);

    final author = (r.sakusha.isNotEmpty) ? r.sakusha : '';
    final haikuText = (r.haiku.isNotEmpty) ? r.haiku : '（俳句なし）';
    final (kami5, naka7, shimo5) = _split575(haikuText);

    // 調整値
    const double outerPad = 16;
    const double cardRadius = 10;
    const double innerPad = 16;

    const double fontSizeHaiku = 28;
    const double fontSizeAuthor = 22;

    const double lineGap = 10;
    const double authorLineGapScale = 0.8;

    const double colGap = 28;

    const double authorBottomMargin = 12;
    const double kamiDownOffset = 6;

    // 画面計算
    final mqd = MediaQuery.of(context);
    final appbarH = kToolbarHeight;
    final viewportH = mqd.size.height - mqd.padding.top - appbarH;
    final firstCardHeight = (viewportH - outerPad * 2).clamp(240.0, 2000.0);

    final advanceHaiku = (fontSizeHaiku + lineGap);
    final advanceAuthor = (fontSizeAuthor + lineGap * authorLineGapScale);

    final colWidthHaiku = fontSizeHaiku * 1.25;
    final colWidthAuthor = fontSizeAuthor * 1.2;

    // 文字数に応じた段差計算
    final kamiLen = kami5.runes.length;
    final nakaLen = naka7.runes.length;

    final kamiTop = kamiDownOffset;
    final nakaTop = kamiTop + kamiLen * advanceHaiku;
    final shimoTop = nakaTop + nakaLen * advanceHaiku;

    return Scaffold(
      appBar: AppBar(
        title: const Text('詳細画面'),
        leading: IconButton(
          tooltip: '戻る',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            tooltip: 'ホーム',
            icon: const Icon(Icons.home),
            onPressed: () => Navigator.popUntil(context, (route) => route.isFirst),
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          // ── 1ページ目：俳句 ＋ 作者 ──────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(outerPad),
              child: Container(
                height: firstCardHeight,
                width: double.infinity,
                padding: const EdgeInsets.all(innerPad),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8F8F8),
                  border: Border.all(color: Colors.black12),
                  borderRadius: BorderRadius.circular(cardRadius),
                ),
                child: LayoutBuilder(
                  builder: (ctx, cs) {
                    final W = cs.maxWidth;
                    final H = cs.maxHeight;

                    final rightInset = innerPad;
                    final xKami = rightInset;
                    final xNaka = rightInset + colWidthHaiku + colGap;
                    final xShimo = rightInset + (colWidthHaiku + colGap) * 2;
                    final xAuthor = rightInset + (colWidthHaiku + colGap) * 3 + 10;

                    final authorLen = author.runes.length;
                    final authorHeightNeeded = authorLen * advanceAuthor;
                    double authorTop = H - authorBottomMargin - authorHeightNeeded;
                    if (authorTop < innerPad) authorTop = innerPad;

                    return Stack(
                      clipBehavior: Clip.hardEdge,
                      children: [
                        Positioned(
                          right: xKami,
                          top: kamiTop,
                          width: colWidthHaiku,
                          height: H,
                          child: VerticalText(
                            text: kami5,
                            style: const TextStyle(
                              fontSize: fontSizeHaiku,
                              fontWeight: FontWeight.w700,
                              color: Colors.black,
                              height: 1,
                            ),
                            lineGap: lineGap,
                            columnGap: 0,
                          ),
                        ),
                        Positioned(
                          right: xNaka,
                          top: nakaTop,
                          width: colWidthHaiku,
                          height: H,
                          child: VerticalText(
                            text: naka7,
                            style: const TextStyle(
                              fontSize: fontSizeHaiku,
                              fontWeight: FontWeight.w700,
                              color: Colors.black,
                              height: 1,
                            ),
                            lineGap: lineGap,
                            columnGap: 0,
                          ),
                        ),
                        Positioned(
                          right: xShimo,
                          top: shimoTop,
                          width: colWidthHaiku,
                          height: H,
                          child: VerticalText(
                            text: shimo5,
                            style: const TextStyle(
                              fontSize: fontSizeHaiku,
                              fontWeight: FontWeight.w700,
                              color: Colors.black,
                              height: 1,
                            ),
                            lineGap: lineGap,
                            columnGap: 0,
                          ),
                        ),
                        Positioned(
                          left: innerPad,
                          top: authorTop,
                          width: colWidthAuthor,
                          child: VerticalText(
                            text: author,
                            style: const TextStyle(
                              fontSize: fontSizeAuthor,
                              color: Colors.black54,
                              fontWeight: FontWeight.w600,
                              height: 1,
                            ),
                            lineGap: lineGap * authorLineGapScale,
                            columnGap: 0,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
          // ── 2ページ目：詳細情報 ──────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(outerPad),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: Colors.black12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_fmt(r.timestamp)} 検出',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      displayEvent,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      r.setsumei.isNotEmpty ? r.setsumei : '(説明なし)',
                      style: const TextStyle(fontSize: 15, height: 1.6),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
