import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// زخرفة هندسية إسلامية خفيفة (نجمة ثمانية متكررة) تُرسم خلف المحتوى.
class IslamicPatternPainter extends CustomPainter {
  const IslamicPatternPainter({required this.color, this.cell = 56});

  final Color color;
  final double cell;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final r = cell * 0.34;
    for (double y = 0; y <= size.height + cell; y += cell) {
      // إزاحة كل صف بنصف خلية لنقش متداخل
      final shift = ((y / cell).round().isOdd) ? cell / 2 : 0.0;
      for (double x = -cell; x <= size.width + cell; x += cell) {
        final c = Offset(x + shift, y);
        canvas.drawPath(_star(c, r), paint);
        canvas.drawCircle(c, r * 0.36, paint);
      }
    }
  }

  /// نجمة ثمانية = مربعان متراكبان أحدهما مُدار 45°.
  Path _star(Offset c, double r) {
    final path = Path();
    for (var k = 0; k < 2; k++) {
      final start = k * math.pi / 4;
      for (var i = 0; i < 4; i++) {
        final a = start + i * math.pi / 2;
        final x = c.dx + math.cos(a) * r;
        final y = c.dy + math.sin(a) * r;
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      path.close();
    }
    return path;
  }

  @override
  bool shouldRepaint(covariant IslamicPatternPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.cell != cell;
}

/// إطار مزخرف مزدوج بزوايا معيّنة — لرأس السورة وبطاقة المشاركة.
class OrnateFrame extends StatelessWidget {
  const OrnateFrame({
    super.key,
    required this.child,
    this.color = AppColors.gold,
    this.fill,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
  });

  final Widget child;
  final Color color;
  final Color? fill;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color, width: 1.6),
          ),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: color.withAlpha(120), width: 0.8),
            ),
            child: child,
          ),
        ),
        // معيّنات صغيرة في الزوايا
        for (final align in const [
          Alignment.topLeft,
          Alignment.topRight,
          Alignment.bottomLeft,
          Alignment.bottomRight,
        ])
          Positioned.fill(
            child: Align(
              alignment: align,
              child: Transform.translate(
                offset: Offset(align.x * 3, align.y * 3),
                child: Transform.rotate(
                  angle: math.pi / 4,
                  child: Container(width: 9, height: 9, color: color),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// يحدّ عرض المحتوى على الأجهزة اللوحية والشاشات العريضة لراحة القراءة،
/// بهوامش جانبية فقط (تبقى القيود المحكمة كما هي فتعمل القوائم القابلة للتمرير بلا مشاكل).
class ReadableWidth extends StatelessWidget {
  const ReadableWidth({super.key, required this.child, this.maxWidth = 760});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final side = (w.isFinite && w > maxWidth) ? (w - maxWidth) / 2 : 0.0;
        return Padding(padding: EdgeInsets.symmetric(horizontal: side), child: child);
      },
    );
  }
}
