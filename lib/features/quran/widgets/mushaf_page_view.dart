import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/arabic_text.dart';
import '../data/mushaf_models.dart';
import '../data/quran_models.dart';
import '../data/quran_repository.dart';
import '../utils/jalalah_highlighter.dart';
import 'mushaf_frame.dart';

/// موضع آية (سورة + رقم) للتمييز والتحديد.
typedef AyahKey = (int surah, int ayah);

/// كلمة معروضة في سطر: نصها، وآيتها.
class _Item {
  const _Item(this.text, this.surah, this.ayah);

  final String text;
  final int surah;
  final int ayah;
}

/// صفحة مصحف كاملة: ترويسة (الجزء والسورة) + إطار مزخرف + 15 سطراً بتوزيع مصحف المدينة + رقم الصفحة.
///
/// تُوزَّع كلمات كل سطر على عرض الصفحة كاملاً (ضبط الأسطر) كما في المصحف المطبوع،
/// ويُختار حجم الخط بحيث يتسع أعرض سطر في الصفحة، فلا تنكسر الأسطر ولا تتغير الكلمات.
class MushafPageView extends StatelessWidget {
  const MushafPageView({
    super.key,
    required this.page,
    required this.repo,
    required this.isAr,
    required this.fontScale,
    required this.highlightJalalah,
    required this.selected,
    required this.highlight,
    required this.bookmark,
    required this.onLongPress,
    required this.onTap,
  });

  final MushafPage page;
  final QuranRepository repo;
  final bool isAr;
  final double fontScale;
  final bool highlightJalalah;
  final AyahKey? selected;
  final AyahKey? highlight;
  final AyahKey? bookmark;
  final void Function(int surah, int ayah) onLongPress;
  final void Function(int surah, int ayah) onTap;

  // حجم القياس المرجعي ونسبة الفراغ بين الكلمات (من حجم الخط)
  static const _refSize = 24.0;
  static const _gapEm = 0.22;

  /// عرض كل كلمة بحجم القياس المرجعي، محفوظ لكل صفحة.
  static final Map<int, List<List<double>>> _widthCache = {};

  static List<_Item> _itemsOf(MushafLine line) {
    final out = <_Item>[];
    for (final seg in line.segments) {
      for (var i = 0; i < seg.words.length; i++) {
        final isLast = i == seg.words.length - 1;
        final marker = isLast && seg.end ? ' ${ArabicText.digits(seg.ayah)}' : '';
        out.add(_Item('${seg.words[i]}$marker', seg.surah, seg.ayah));
      }
      if (seg.words.isEmpty && seg.end) {
        out.add(_Item(' ${ArabicText.digits(seg.ayah)}', seg.surah, seg.ayah));
      }
    }
    return out;
  }

  static List<List<double>> _measure(MushafPage page) {
    return _widthCache.putIfAbsent(page.number, () {
      if (_widthCache.length > 40) _widthCache.remove(_widthCache.keys.first);
      final result = <List<double>>[];
      for (final line in page.lines) {
        if (line.kind != MushafLineKind.text) {
          result.add(const []);
          continue;
        }
        final widths = <double>[];
        for (final item in _itemsOf(line)) {
          final tp = TextPainter(
            text: TextSpan(
              text: item.text,
              style: const TextStyle(fontFamily: AppFonts.quran, fontSize: _refSize, height: 1.0),
            ),
            textDirection: TextDirection.rtl,
            maxLines: 1,
          )..layout();
          widths.add(tp.width);
          tp.dispose();
        }
        result.add(widths);
      }
      return result;
    });
  }

  static double _naturalAtRef(List<double> widths) =>
      widths.fold<double>(0, (a, b) => a + b) + math.max(0, widths.length - 1) * _gapEm * _refSize;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final palette = MushafPalette.resolve(context);
    final surahs = page.surahs;
    final juz = repo.juzOfPage(page.number);
    String n(int v) => isAr ? ArabicText.digits(v) : '$v';

    // الترويسة كما في المصحف: «سورة …» يميناً و«الجزء …» يساراً
    final names = <String>[
      for (final number in surahs)
        if (repo.surah(number) case final Surah s) isAr ? 'سورة ${s.name}' : s.displayName(false),
    ];
    final headerRight = names.join('  •  ');
    final headerLeft = isAr ? 'الجزء ${juzNamesAr[(juz - 1).clamp(0, 29)]}' : 'Juz ${n(juz)}';
    final headerStyle = TextStyle(
      fontFamily: AppFonts.reading,
      fontSize: 14.5,
      fontWeight: FontWeight.w700,
      color: palette.ink,
    );

    return ColoredBox(
      color: palette.paper,
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: LayoutBuilder(builder: (context, box) {
          final w = box.maxWidth;
          final h = box.maxHeight;
          const headH = 26.0;
          const footH = 30.0;
          final margin = w < 420 ? 6.0 : 14.0;
          final band = w < 420 ? 11.0 : 15.0;
          final pad = w < 420 ? 6.0 : 12.0;

          final frameW = w - 2 * margin;
          final frameH = h - headH - footH - margin;
          final areaW = frameW - 2 * (band + pad + 2);
          final areaH = frameH - 2 * (band + pad);
          const fraction = 1.0; // حجم ثابت: الأسطر داخل الإطار دائماً
          // هامش صغير داخل الإطار لامتداد رسم الحروف (الهمزات والذيول) عند طرفي السطر
          final textW = areaW * fraction * 0.965;
          const lineCount = 15;
          final lineH = areaH / lineCount;

          // حجم الخط: يتسع به أعرض سطر في الصفحة، ولا يزيد على ارتفاع السطر.
          final widths = _measure(page);
          var widest = 1.0;
          for (final l in widths) {
            if (l.isNotEmpty) widest = math.max(widest, _naturalAtRef(l));
          }
          final fontW = _refSize * textW / widest;
          final fontSize = math.min(math.min(fontW, lineH / 1.5), 46.0);
          final gap = _gapEm * fontSize;
          final scale = fontSize / _refSize;

          final lines = page.lines;
          // الصفحتان الأولى والثانية: 8 أسطر فقط، تُوسَّط رأسياً.
          final vPad = lines.length < lineCount ? (lineCount - lines.length) * lineH / 2 : 0.0;

          final style = TextStyle(
            fontFamily: AppFonts.quran,
            fontSize: fontSize,
            height: 1.0,
            color: palette.ink,
          );

          Widget buildLine(int index) {
            final line = lines[index];
            switch (line.kind) {
              case MushafLineKind.empty:
                return SizedBox(height: lineH);
              case MushafLineKind.surahHeader:
                final s = repo.surah(line.surah);
                return SizedBox(
                  height: lineH,
                  width: textW,
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: lineH * 0.08),
                    child: SurahBanner(
                      name: s?.name ?? '',
                      number: line.surah,
                      ayahCount: s?.ayahCount ?? 0,
                      palette: palette,
                      fontSize: math.min(fontSize * 1.25, lineH * 0.52),
                      digits: ArabicText.digits,
                    ),
                  ),
                );
              case MushafLineKind.basmala:
                final basmala = repo.basmala;
                return SizedBox(
                  height: lineH,
                  width: textW,
                  child: Center(
                    child: basmala == null
                        ? null
                        : FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text.rich(
                              JalalahHighlighter.build(
                                basmala,
                                style: style.copyWith(fontSize: fontSize * 1.05),
                                brightness: brightness,
                                enabled: highlightJalalah,
                              ),
                              textDirection: TextDirection.rtl,
                              maxLines: 1,
                            ),
                          ),
                  ),
                );
              case MushafLineKind.text:
                final items = _itemsOf(line);
                final natural = _naturalAtRef(widths[index]) * scale;
                final justify = natural >= textW * 0.80;
                return SizedBox(
                  height: lineH,
                  width: textW,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(
                      width: justify ? math.max(textW, natural) : null,
                      height: lineH,
                      child: Row(
                        textDirection: TextDirection.rtl,
                        mainAxisSize: justify ? MainAxisSize.max : MainAxisSize.min,
                        mainAxisAlignment: justify ? MainAxisAlignment.spaceBetween : MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          for (final item in items) _word(context, item, style, gap, brightness, palette),
                        ],
                      ),
                    ),
                  ),
                );
            }
          }

          return Column(
            children: [
              SizedBox(
                height: headH,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: margin + 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(headerRight,
                            maxLines: 1, overflow: TextOverflow.ellipsis, style: headerStyle),
                      ),
                      const SizedBox(width: 8),
                      Text(headerLeft, style: headerStyle),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: margin),
                child: SizedBox(
                  width: frameW,
                  height: frameH,
                  child: CustomPaint(
                    painter: MushafFramePainter(palette, band: band),
                    child: Padding(
                      padding: EdgeInsets.all(band + pad),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: Padding(
                          padding: EdgeInsets.only(top: vPad),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [for (var i = 0; i < lines.length; i++) buildLine(i)],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: footH,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                    decoration: BoxDecoration(
                      border: Border.all(color: palette.red, width: 1.2),
                      borderRadius: BorderRadius.circular(12),
                      color: palette.paper,
                    ),
                    child: Text(
                      n(page.number),
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: palette.ink),
                    ),
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _word(
    BuildContext context,
    _Item item,
    TextStyle style,
    double gap,
    Brightness brightness,
    MushafPalette palette,
  ) {
    final key = (item.surah, item.ayah);
    Color? bg;
    if (selected == key) {
      bg = AppColors.gold.withAlpha(brightness == Brightness.dark ? 80 : 70);
    } else if (highlight == key) {
      bg = AppColors.gold.withAlpha(brightness == Brightness.dark ? 55 : 45);
    } else if (bookmark == key) {
      bg = palette.red.withAlpha(brightness == Brightness.dark ? 45 : 24);
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onTap(item.surah, item.ayah),
      onLongPress: () => onLongPress(item.surah, item.ayah),
      child: Container(
        color: bg,
        padding: EdgeInsets.symmetric(horizontal: gap / 2),
        child: Text.rich(
          JalalahHighlighter.build(
            item.text,
            style: style,
            brightness: brightness,
            enabled: highlightJalalah,
          ),
          textDirection: TextDirection.rtl,
          maxLines: 1,
          softWrap: false,
        ),
      ),
    );
  }
}
