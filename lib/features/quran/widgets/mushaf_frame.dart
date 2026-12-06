import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// ألوان صفحة المصحف على طراز مصحف المدينة (طبعة لفظ الجلالة بالأحمر):
/// ورق أبيض، حبر أسود، وزخرفة الإطار بالأسود والأحمر.
class MushafPalette {
  const MushafPalette({
    required this.paper,
    required this.ink,
    required this.red,
    required this.line,
    required this.bannerFill,
    required this.muted,
  });

  final Color paper;
  final Color ink;
  final Color red;

  /// خطوط الإطار (أسود في الوضع الفاتح).
  final Color line;
  final Color bannerFill;
  final Color muted;

  static const light = MushafPalette(
    paper: Color(0xFFFFF6E3), // ورق كريمي مثل المصحف الورقي
    ink: Color(0xFF1A1208),
    red: Color(0xFFC62828),
    line: Color(0xFF1A1A1A),
    bannerFill: Color(0xFFEDEDED),
    muted: Color(0xFF5C5C5C),
  );

  static const dark = MushafPalette(
    paper: AppColors.mushafNight,
    ink: AppColors.mushafInkNight,
    red: Color(0xFFEF5350),
    line: Color(0xFFBDB6A8),
    bannerFill: Color(0xFF242424),
    muted: Color(0xFFA9A398),
  );

  /// ورق أبيض ناصع.
  static const white = MushafPalette(
    paper: Color(0xFFFFFFFF),
    ink: Color(0xFF111111),
    red: Color(0xFFC62828),
    line: Color(0xFF1A1A1A),
    bannerFill: Color(0xFFF0F0F0),
    muted: Color(0xFF5C5C5C),
  );

  static MushafPalette of(Brightness b) => b == Brightness.dark ? dark : light;

  /// لون الخلفية المختار في القارئ (كريمي/أبيض/ليلي)، وإلا حسب وضع التطبيق.
  static MushafPalette resolve(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MushafPaletteScope>()?.palette ??
      of(Theme.of(context).brightness);

  static MushafPalette forMode(String mode) => switch (mode) {
        'white' => white,
        'night' => dark,
        _ => light,
      };
}

/// يمرّر لون خلفية المصحف المختار إلى صفحات القارئ.
class MushafPaletteScope extends InheritedWidget {
  const MushafPaletteScope({super.key, required this.palette, required super.child});

  final MushafPalette palette;

  @override
  bool updateShouldNotify(MushafPaletteScope old) => old.palette != palette;
}

Paint _stroke(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..isAntiAlias = true;

/// زهرة صغيرة بأربع بتلات (زخرفة الإطار).
void _flower(Canvas canvas, Offset c, double r, Paint fill, Paint center) {
  for (var i = 0; i < 4; i++) {
    final a = i * math.pi / 2;
    canvas.drawCircle(Offset(c.dx + math.cos(a) * r * 0.55, c.dy + math.sin(a) * r * 0.55), r * 0.45, fill);
  }
  canvas.drawCircle(c, r * 0.28, center);
}

/// معيّن صغير.
void _lozenge(Canvas canvas, Offset c, double w, double h, Paint p) {
  final path = Path()
    ..moveTo(c.dx, c.dy - h)
    ..lineTo(c.dx + w, c.dy)
    ..lineTo(c.dx, c.dy + h)
    ..lineTo(c.dx - w, c.dy)
    ..close();
  canvas.drawPath(path, p);
}

/// إطار الصفحة: خط خارجي، شريط زخرفي (سلسلة زهور حمراء ومعيّنات سوداء يصل بينها خط متموّج)،
/// ثم خط داخلي أسود وخط أحمر رفيع، وأركان مربعة بزهرة.
class MushafFramePainter extends CustomPainter {
  const MushafFramePainter(this.palette, {this.band = 12});

  final MushafPalette palette;
  final double band;

  @override
  void paint(Canvas canvas, Size size) {
    final outer = (Offset.zero & size).deflate(1.2);
    final inner = outer.deflate(band);
    final p = palette;

    canvas.drawRect(outer, _stroke(p.line, 1.6));
    canvas.drawRect(outer.deflate(2.4), _stroke(p.line, 0.6));
    canvas.drawRect(inner, _stroke(p.line, 1.3));
    canvas.drawRect(inner.deflate(2.6), _stroke(p.red, 0.9));

    final mid = outer.deflate(band / 2);
    final red = Paint()..color = p.red;
    final black = Paint()..color = p.line;
    final dot = Paint()..color = p.paper;
    final wave = _stroke(p.line, 0.7);
    final step = band * 1.5;

    void side(Offset a, Offset b) {
      final len = (b - a).distance;
      final n = math.max(2, (len / step).floor());
      final dir = (b - a) / len;
      final normal = Offset(-dir.dy, dir.dx);
      // خط متموّج بين العناصر
      final path = Path()..moveTo(a.dx, a.dy);
      for (var i = 0; i < n; i++) {
        final s = a + dir * (len * i / n);
        final e = a + dir * (len * (i + 1) / n);
        final c = (s + e) / 2 + normal * (band * 0.28 * (i.isEven ? 1 : -1));
        path.quadraticBezierTo(c.dx, c.dy, e.dx, e.dy);
      }
      canvas.drawPath(path, wave);
      for (var i = 1; i < n; i++) {
        final c = a + dir * (len * i / n);
        if (i.isEven) {
          _flower(canvas, c, band * 0.42, red, dot);
        } else {
          final horizontal = dir.dx.abs() > dir.dy.abs();
          _lozenge(canvas, c, horizontal ? band * 0.26 : band * 0.16, horizontal ? band * 0.16 : band * 0.26, black);
        }
      }
    }

    final cut = band * 0.9;
    side(Offset(mid.left + cut, mid.top), Offset(mid.right - cut, mid.top));
    side(Offset(mid.left + cut, mid.bottom), Offset(mid.right - cut, mid.bottom));
    side(Offset(mid.left, mid.top + cut), Offset(mid.left, mid.bottom - cut));
    side(Offset(mid.right, mid.top + cut), Offset(mid.right, mid.bottom - cut));

    // الأركان: مربع بزهرة حمراء
    for (final c in [mid.topLeft, mid.topRight, mid.bottomLeft, mid.bottomRight]) {
      final r = Rect.fromCenter(center: c, width: band * 1.15, height: band * 1.15);
      canvas.drawRect(r, Paint()..color = p.paper);
      canvas.drawRect(r, _stroke(p.line, 1.0));
      _flower(canvas, c, band * 0.45, red, dot);
    }
  }

  @override
  bool shouldRepaint(covariant MushafFramePainter old) => old.palette != palette || old.band != band;
}

/// لوحة عنوان السورة كما في المصحف المطبوع: شريط رمادي بحافة حمراء مزخرفة،
/// في وسطه اسم السورة، وعلى جانبيه خانتا «ترتيبها» و«آياتها».
class SurahBanner extends StatelessWidget {
  const SurahBanner({
    super.key,
    required this.name,
    required this.number,
    required this.ayahCount,
    required this.palette,
    required this.fontSize,
    required this.digits,
  });

  final String name;
  final int number;
  final int ayahCount;
  final MushafPalette palette;
  final double fontSize;
  final String Function(int) digits;

  @override
  Widget build(BuildContext context) {
    final small = TextStyle(
      fontFamily: AppFonts.reading,
      fontSize: fontSize * 0.42,
      height: 1.05,
      color: palette.ink,
      fontWeight: FontWeight.w700,
    );
    return LayoutBuilder(builder: (context, box) {
      final boxW = math.min(box.maxHeight * 1.25, box.maxWidth * 0.16);
      return CustomPaint(
        painter: _BannerPainter(palette, boxW),
        child: Row(
          textDirection: TextDirection.rtl,
          children: [
            SizedBox(
              width: boxW,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('ترتيبها\n${digits(number)}', textAlign: TextAlign.center, style: small),
              ),
            ),
            Expanded(
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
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
            ),
            SizedBox(
              width: boxW,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('آياتها\n${digits(ayahCount)}', textAlign: TextAlign.center, style: small),
              ),
            ),
          ],
        ),
      );
    });
  }
}

class _BannerPainter extends CustomPainter {
  const _BannerPainter(this.p, this.boxW);

  final MushafPalette p;
  final double boxW;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(1);
    canvas.drawRect(rect, Paint()..color = p.bannerFill);

    // حافة حمراء متموّجة (أقواس صغيرة) أعلى الشريط وأسفله
    final red = Paint()..color = p.red;
    final arcR = size.height * 0.09;
    final n = math.max(6, (rect.width / (arcR * 3)).floor());
    for (var i = 0; i <= n; i++) {
      final x = rect.left + rect.width * i / n;
      canvas.drawCircle(Offset(x, rect.top + arcR * 0.6), arcR * 0.55, red);
      canvas.drawCircle(Offset(x, rect.bottom - arcR * 0.6), arcR * 0.55, red);
    }
    canvas.drawRect(rect, _stroke(p.red, 1.8));
    canvas.drawRect(rect.deflate(arcR * 1.6), _stroke(p.line, 0.8));

    // خانتا «ترتيبها» و«آياتها»
    for (final r in [
      Rect.fromLTWH(rect.right - boxW, rect.top, boxW, rect.height),
      Rect.fromLTWH(rect.left, rect.top, boxW, rect.height),
    ]) {
      final box = r.deflate(arcR * 1.6);
      canvas.drawRect(box, Paint()..color = p.paper);
      canvas.drawRect(box, _stroke(p.red, 1.1));
    }
  }

  @override
  bool shouldRepaint(covariant _BannerPainter old) => old.p != p || old.boxW != boxW;
}

/// أسماء الأجزاء كما تُكتب في ترويسة المصحف.
const juzNamesAr = [
  'الأول', 'الثاني', 'الثالث', 'الرابع', 'الخامس', 'السادس', 'السابع', 'الثامن', 'التاسع', 'العاشر',
  'الحادي عشر', 'الثاني عشر', 'الثالث عشر', 'الرابع عشر', 'الخامس عشر', 'السادس عشر', 'السابع عشر',
  'الثامن عشر', 'التاسع عشر', 'العشرون', 'الحادي والعشرون', 'الثاني والعشرون', 'الثالث والعشرون',
  'الرابع والعشرون', 'الخامس والعشرون', 'السادس والعشرون', 'السابع والعشرون', 'الثامن والعشرون',
  'التاسع والعشرون', 'الثلاثون',
];
