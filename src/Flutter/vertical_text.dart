// lib/widgets/vertical_text.dart
import 'package:flutter/material.dart';

/// 表示専用の簡易縦書きテキスト（編集不可）
/// - 1文字ずつ縦に並べる
/// - 下端で折り返し、右→左に列が増える
/// - 等幅カラム（ざっくり）：columnWidth = 文字サイズ * 1.1
class VerticalText extends StatelessWidget {
  final String text;
  final TextStyle style;
  final double lineGap;
  final double columnGap;
  final String ellipsis;

  const VerticalText({
    super.key,
    required this.text,
    this.style = const TextStyle(fontSize: 16),
    this.lineGap = 2,
    this.columnGap = 8,
    this.ellipsis = '…',
  });

  @override
  Widget build(BuildContext context) {
    // ★ 親から来た制約に合わせて CustomPaint のサイズを決める
    return LayoutBuilder(
      builder: (context, constraints) {
        // 無限が来たときのフォールバック（ほぼ来ませんが保険）
        final w = constraints.hasBoundedWidth ? constraints.maxWidth : 200.0;
        final h = constraints.hasBoundedHeight ? constraints.maxHeight : 200.0;
        return CustomPaint(
          painter: _VerticalTextPainter(
            text: text,
            style: style,
            lineGap: lineGap,
            columnGap: columnGap,
            ellipsis: ellipsis,
          ),
          size: Size(w, h),
        );
      },
    );
  }
}

class _VerticalTextPainter extends CustomPainter {
  final String text;
  final TextStyle style;
  final double lineGap;
  final double columnGap;
  final String ellipsis;

  _VerticalTextPainter({
    required this.text,
    required this.style,
    required this.lineGap,
    required this.columnGap,
    required this.ellipsis,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final tp = TextPainter(
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.left,
    );

    final fontSize = style.fontSize ?? 16;
    final lineAdvance = fontSize + lineGap;
    final columnWidth = fontSize * 1.1;

    double columnRight = size.width; // 右端スタート
    double y = 0;

    final runes = text.runes.toList();
    for (var i = 0; i < runes.length; i++) {
      final ch = String.fromCharCode(runes[i]);

      // 下端に到達で次の列へ（右→左）
      if (y + lineAdvance > size.height) {
        if (columnRight - columnWidth < 0) {
          _drawEllipsis(canvas, tp,
              Offset(columnRight - columnWidth, size.height - lineAdvance));
          break;
        }
        columnRight -= (columnWidth + columnGap);
        y = 0;
      }

      tp.text = TextSpan(text: ch, style: style);
      tp.layout();
      final dx = columnRight - tp.width;
      tp.paint(canvas, Offset(dx, y));
      y += lineAdvance;

      // もう列を作れない & まだ文字が残る → 省略記号
      if (columnRight - columnWidth < 0 &&
          i < runes.length - 1 &&
          y + lineAdvance > size.height) {
        _drawEllipsis(canvas, tp,
            Offset(columnRight - columnWidth, size.height - lineAdvance));
        break;
      }
    }
  }

  void _drawEllipsis(Canvas canvas, TextPainter tp, Offset offset) {
    tp.text = TextSpan(text: ellipsis, style: style);
    tp.layout();
    tp.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _VerticalTextPainter old) {
    return text != old.text ||
        style != old.style ||
        lineGap != old.lineGap ||
        columnGap != old.columnGap ||
        ellipsis != old.ellipsis;
  }
}
