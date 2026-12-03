import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// ألوان إطار المصحف حسب الوضع.
class MushafPalette {
  const MushafPalette({
    required this.paper,
    required this.ink,
    required this.gold,
    required this.teal,
    required this.band,
    required this.bannerFill,
  });

  final Color paper;
  final Color ink;
  final Color gold;
  final Color teal;
  final Color band;
  final Color bannerFill;

  static const light = MushafPalette(
    paper: AppColors.mushafPaper,
    ink: Color(0xFF16201E),
    gold: Color(0xFFB8893A),
    teal: Color(0xFF1F6F66),
    band: Color(0xFFF0E4C4),
    bannerFill: Color(0xFFF3EAD3),
  );

  static const dark = MushafPalette(
    paper: AppColors.mushafNight,
    ink: AppColors.mushafInkNight,
    gold: Color(0xFFC9A24B),
    teal: Color(0xFF4DA396),
    band: Color(0xFF1C2724),
    bannerFill: Color(0xFF1A2320),
  );

  static MushafPalette of(Brightness b) => b == Brightness.dark ? dark : light;
}

/// الإطار المزخرف لصفحة المصحف: شريط زخرفي بمعيّنات بين خطّين ذهبيين، وأركان بنجمة ثمانية.
class MushafFramePainter extends CustomPainter {
  const MushafFramePainter(this.palette, {this.band = 12});

  final MushafPalette palette;
  final double band;

  @override
  void paint(Canvas canvas, Size size) {
    final outer = (Offset.zero & size).deflate(1.5);
    final inner = outer.deflate(band);

    // خلفية الشريط
    final ring = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(outer)
      ..addRect(inner);
    canvas.drawPath(ring, Paint()..color = palette.band);

    Paint stroke(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w;

    canvas.drawRect(outer, stroke(palette.gold, 2.4));
    canvas.drawRect(outer.deflate(3.2), stroke(palette.teal, 0.8));
    canvas.drawRect(inner, stroke(palette.gold, 1.6));
    canvas.drawRect(inner.inflate(-2.6), stroke(palette.teal, 0.7));

    // معيّنات على طول الشريط (على مسافات متساوية)
    final mid = outer.deflate(band / 2);
    final step = band * 1.25;
    final dPaint = Paint()..color = palette.gold.withAlpha(190);
    final half = band * 0.22;
    void diamond(Offset c) {
      final p = Path()
        ..moveTo(c.dx, c.dy - half)
        ..lineTo(c.dx + half, c.dy)
        ..lineTo(c.dx, c.dy + half)
        ..lineTo(c.dx - half, c.dy)
        ..close();
      canvas.drawPath(p, dPaint);
    }

    final cornerReserve = band * 1.0;
    final nx = math.max(1, ((mid.width - 2 * cornerReserve) / step).floor());
    final ny = math.max(1, ((mid.height - 2 * cornerReserve) / step).floor());
    for (var i = 0; i <= nx; i++) {
      final x = mid.left + cornerReserve + (mid.width - 2 * cornerReserve) * i / nx;
      diamond(Offset(x, mid.top));
      diamond(Offset(x, mid.bottom));
    }
    for (var i = 0; i <= ny; i++) {
      final y = mid.top + cornerReserve + (mid.height - 2 * cornerReserve) * i / ny;
      diamond(Offset(mid.left, y));
      diamond(Offset(mid.right, y));
    }

    // الأركان: نجمة ثمانية داخل مربع
    for (final c in [mid.topLeft, mid.topRight, mid.bottomLeft, mid.bottomRight]) {
      final r = band * 0.62;
      canvas.drawRect(Rect.fromCenter(center: c, width: band, height: band), Paint()..color = palette.paper);
      final star = Path();
      for (var k = 0; k < 2; k++) {
        for (var i = 0; i < 4; i++) {
          final a = k * math.pi / 4 + i * math.pi / 2;
          final p = Offset(c.dx + math.cos(a) * r, c.dy + math.sin(a) * r);
          i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
        }
        star.close();
      }
      canvas.drawPath(star, Paint()..color = palette.gold.withAlpha(70));
      canvas.drawPath(star, stroke(palette.gold, 1.1));
      canvas.drawCircle(c, band * 0.12, Paint()..color = palette.teal);
    }
  }

  @override
  bool shouldRepaint(covariant MushafFramePainter old) => old.palette != palette || old.band != band;
}

/// لوحة عنوان السورة: مستطيل بحواف ذهبية مزدوجة وزخارف جانبية، يتوسطه اسم السورة.
class SurahBanner extends StatelessWidget {
  const SurahBanner({super.key, required this.name, required this.palette, required this.fontSize});

  final String name;
  final MushafPalette palette;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _BannerPainter(palette),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 34),
            child: Text(
              'سُورَةُ $name',
              textDirection: TextDirection.rtl,
              maxLines: 1,
              style: TextStyle(
                fontFamily: AppFonts.reading,
                fontSize: fontSize,
                height: 1.1,
                fontWeight: FontWeight.w700,
                color: palette.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BannerPainter extends CustomPainter {
  const _BannerPainter(this.p);

  final MushafPalette p;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height).deflate(1.5);
    final rr = RRect.fromRectAndRadius(rect, Radius.circular(size.height * 0.18));
    canvas.drawRRect(rr, Paint()..color = p.bannerFill);
    Paint stroke(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w;
    canvas.drawRRect(rr, stroke(p.gold, 2));
    canvas.drawRRect(rr.deflate(3.4), stroke(p.teal, 0.9));

    // نجمة ثمانية في كل طرف
    final r = size.height * 0.26;
    for (final cx in [size.height * 0.5 + 4, size.width - size.height * 0.5 - 4]) {
      final c = Offset(cx, size.height / 2);
      final star = Path();
      for (var k = 0; k < 2; k++) {
        for (var i = 0; i < 4; i++) {
          final a = k * math.pi / 4 + i * math.pi / 2;
          final pt = Offset(c.dx + math.cos(a) * r, c.dy + math.sin(a) * r);
          i == 0 ? star.moveTo(pt.dx, pt.dy) : star.lineTo(pt.dx, pt.dy);
        }
        star.close();
      }
      canvas.drawPath(star, Paint()..color = p.gold.withAlpha(60));
      canvas.drawPath(star, stroke(p.gold, 1.2));
      canvas.drawCircle(c, r * 0.28, Paint()..color = p.teal);
    }
  }

  @override
  bool shouldRepaint(covariant _BannerPainter old) => old.p != p;
}
