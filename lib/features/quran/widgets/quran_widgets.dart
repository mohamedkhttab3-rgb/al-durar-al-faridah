import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/l10n/strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/arabic_text.dart';
import '../../../core/widgets/ornaments.dart';
import '../data/quran_models.dart';
import '../utils/jalalah_highlighter.dart';

/// رقم داخل نجمة ثمانية مزخرفة (فهرس السور).
class StarNumber extends StatelessWidget {
  const StarNumber(this.number, {super.key, this.size = 46});

  final int number;
  final double size;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _StarFramePainter(AppColors.gold, primary.withAlpha(18)),
        child: Center(
          child: Text(
            ArabicText.digits(number),
            style: TextStyle(
              fontSize: size * (number > 99 ? 0.27 : 0.32),
              fontWeight: FontWeight.w700,
              color: primary,
            ),
          ),
        ),
      ),
    );
  }
}

class _StarFramePainter extends CustomPainter {
  const _StarFramePainter(this.stroke, this.fill);

  final Color stroke;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 * 0.92;
    final path = Path();
    for (var k = 0; k < 2; k++) {
      final start = k * math.pi / 4;
      for (var i = 0; i < 4; i++) {
        final a = start + i * math.pi / 2 + math.pi / 4;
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
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(
      path,
      Paint()
        ..color = stroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );
  }

  @override
  bool shouldRepaint(covariant _StarFramePainter oldDelegate) =>
      oldDelegate.stroke != stroke || oldDelegate.fill != fill;
}

/// رأس السورة: إطار مزخرف باسم السورة ونوعها وعدد آياتها، ثم البسملة (إلا التوبة).
class SurahHeader extends StatelessWidget {
  const SurahHeader({
    super.key,
    required this.surah,
    required this.basmala,
    required this.fontScale,
    required this.highlightJalalah,
  });

  final Surah surah;

  /// null ⇒ لا تُعرض البسملة (الفاتحة: البسملة آيتها الأولى، والتوبة: بلا بسملة).
  final String? basmala;
  final double fontScale;
  final bool highlightJalalah;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final ink = dark ? AppColors.mushafInkNight : AppColors.ink;
    final side = TextStyle(fontSize: 12.5, color: ink.withAlpha(170), fontWeight: FontWeight.w600);
    final s = S.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        children: [
          OrnateFrame(
            fill: dark ? const Color(0xFF1A1A1A) : const Color(0xFFF3EAD3),
            child: Row(
              children: [
                SizedBox(
                  width: 70,
                  child: Text(s.revelation(surah.isMeccan), style: side, textAlign: TextAlign.center),
                ),
                Expanded(
                  child: Text(
                    'سُورَةُ ${surah.name}',
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: AppFonts.reading,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: dark ? AppColors.goldSoft : AppColors.emeraldDeep,
                    ),
                  ),
                ),
                SizedBox(
                  width: 70,
                  child: Text(
                    s.surahAyahs(surah.ayahCount),
                    style: side,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
          if (basmala != null) ...[
            const SizedBox(height: 14),
            Text.rich(
              JalalahHighlighter.build(
                basmala!,
                style: TextStyle(
                  fontFamily: AppFonts.quran,
                  fontSize: 26 * fontScale,
                  height: 1.9,
                  color: ink,
                ),
                brightness: theme.brightness,
                enabled: highlightJalalah,
              ),
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
            ),
          ],
        ],
      ),
    );
  }
}
