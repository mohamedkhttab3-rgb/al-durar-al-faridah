import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/arabic_text.dart';
import '../data/mushaf_v2.dart';
import '../data/quran_models.dart';
import '../data/quran_repository.dart';
import '../utils/jalalah_highlighter.dart';
import 'mushaf_frame.dart';
import 'mushaf_page_view.dart' show AyahKey;

/// صفحة من مصحف المدينة مرسومة بخط مجمع الملك فهد الخاص بها (QCF V2):
/// كل كلمة حرف واحد في خط الصفحة يرسمها كما في المصحف المطبوع تماماً،
/// والأسطر الخمسة عشر موزعة كما في الطبعة.
class MushafV2PageView extends StatefulWidget {
  const MushafV2PageView({
    super.key,
    required this.pageNumber,
    required this.data,
    required this.repo,
    required this.isAr,
    required this.fontScale,
    required this.colorNames,
    required this.selected,
    required this.highlight,
    required this.bookmark,
    required this.onTap,
    required this.onLongPress,
  });

  final int pageNumber;
  final MushafV2 data;
  final QuranRepository repo;
  final bool isAr;
  final double fontScale;

  /// تلوين لفظ الجلالة وأسماء الله ولفظ الرب بالأحمر.
  final bool colorNames;
  final AyahKey? selected;
  final AyahKey? highlight;
  final AyahKey? bookmark;
  final void Function(int surah, int ayah) onTap;
  final void Function(int surah, int ayah) onLongPress;

  @override
  State<MushafV2PageView> createState() => _MushafV2PageViewState();
}

class _Glyph {
  const _Glyph(this.code, this.surah, this.ayah, this.red, this.marker);

  final String code;
  final int surah;
  final int ayah;
  final bool red;

  /// رمز رقم الآية.
  final bool marker;
}

class _MushafV2PageViewState extends State<MushafV2PageView> {
  late Future<bool> _ready;

  static const _refSize = 40.0;
  static const _gapEm = 0.12;

  /// عرض كل رمز بحجم القياس المرجعي، لكل صفحة.
  static final Map<int, List<List<double>>> _widthCache = {};

  @override
  void initState() {
    super.initState();
    _ready = _load();
  }

  @override
  void didUpdateWidget(covariant MushafV2PageView old) {
    super.didUpdateWidget(old);
    if (old.pageNumber != widget.pageNumber) _ready = _load();
  }

  Future<bool> _load() async {
    final page = await QcfFonts.ensure(widget.pageNumber);
    final hasBasmala = widget.data.pages[widget.pageNumber - 1].any((l) => l.kind == V2LineKind.basmala);
    if (hasBasmala) await QcfFonts.ensure(1);
    return page;
  }

  /// كل كلمة، ورمز رقم الآية عنصر مستقل بعدها.
  static List<_Glyph> _glyphs(V2Line line) {
    final out = <_Glyph>[];
    for (final w in line.words) {
      final parts = w.code.split(' ');
      for (var i = 0; i < parts.length; i++) {
        if (parts[i].isEmpty) continue;
        final isMarker = parts.length > 1 && i == parts.length - 1;
        out.add(_Glyph(parts[i], w.surah, w.ayah, w.red && !isMarker, isMarker));
      }
    }
    return out;
  }

  List<List<double>> _measure() {
    final p = widget.pageNumber;
    return _widthCache.putIfAbsent(p, () {
      if (_widthCache.length > 30) _widthCache.remove(_widthCache.keys.first);
      final style = TextStyle(fontFamily: QcfFonts.family(p), fontSize: _refSize);
      return [
        for (final line in widget.data.pages[p - 1])
          if (line.kind != V2LineKind.text)
            const <double>[]
          else
            [
              for (final g in _glyphs(line))
                (TextPainter(
                  text: TextSpan(text: g.code, style: style),
                  textDirection: TextDirection.rtl,
                  maxLines: 1,
                )..layout())
                    .width,
            ],
      ];
    });
  }

  static double _natural(List<double> widths) =>
      widths.fold<double>(0, (a, b) => a + b) + math.max(0, widths.length - 1) * _gapEm * _refSize;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final palette = MushafPalette.of(brightness);
    return ColoredBox(
      color: palette.paper,
      child: FutureBuilder<bool>(
        future: _ready,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator(strokeWidth: 2));
          }
          return _page(context, palette, brightness);
        },
      ),
    );
  }

  Widget _page(BuildContext context, MushafPalette palette, Brightness brightness) {
    final p = widget.pageNumber;
    final repo = widget.repo;
    final isAr = widget.isAr;
    final lines = widget.data.pages[p - 1];
    final juz = repo.juzOfPage(p);
    String n(int v) => isAr ? ArabicText.digits(v) : '$v';

    final names = <String>[
      for (final number in widget.data.surahsOn(p))
        if (repo.surah(number) case final Surah s) isAr ? 'سورة ${s.name}' : s.displayName(false),
    ];
    final headerStyle = TextStyle(
      fontFamily: AppFonts.reading,
      fontSize: 14.5,
      fontWeight: FontWeight.w700,
      color: palette.ink,
    );
    final red = brightness == Brightness.dark ? JalalahHighlighter.darkColor : JalalahHighlighter.lightColor;

    return Directionality(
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
        final textW = areaW * widget.fontScale.clamp(0.7, 1.0).toDouble();
        const lineCount = 15;
        final lineH = areaH / lineCount;

        // حجم الخط: يتسع به أعرض سطر، ولا يتجاوز ارتفاع السطر (ارتفاع رموز الخط ≈ 1.95 من حجمه).
        final widths = _measure();
        var widest = 1.0;
        for (final l in widths) {
          if (l.isNotEmpty) widest = math.max(widest, _natural(l));
        }
        final fontSize = math.min(math.min(_refSize * textW / widest, lineH / 1.9), 60.0);
        final scale = fontSize / _refSize;
        final gap = _gapEm * fontSize;
        final vPad = lines.length < lineCount ? (lineCount - lines.length) * lineH / 2 : 0.0;
        final style = TextStyle(fontFamily: QcfFonts.family(p), fontSize: fontSize, color: palette.ink);

        Widget glyph(_Glyph g) {
          final key = (g.surah, g.ayah);
          Color? bg;
          if (widget.selected == key) {
            bg = AppColors.gold.withAlpha(brightness == Brightness.dark ? 80 : 70);
          } else if (widget.highlight == key) {
            bg = AppColors.gold.withAlpha(brightness == Brightness.dark ? 55 : 45);
          } else if (widget.bookmark == key) {
            bg = palette.red.withAlpha(brightness == Brightness.dark ? 45 : 24);
          }
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => widget.onTap(g.surah, g.ayah),
            onLongPress: () => widget.onLongPress(g.surah, g.ayah),
            child: Container(
              color: bg,
              padding: EdgeInsets.symmetric(horizontal: gap / 2),
              child: Text(
                g.code,
                maxLines: 1,
                softWrap: false,
                textDirection: TextDirection.rtl,
                style: g.red && widget.colorNames ? style.copyWith(color: red) : style,
              ),
            ),
          );
        }

        Widget buildLine(int i) {
          final line = lines[i];
          switch (line.kind) {
            case V2LineKind.surahHeader:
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
                    fontSize: math.min(fontSize * 0.95, lineH * 0.5),
                    digits: ArabicText.digits,
                  ),
                ),
              );
            case V2LineKind.basmala:
              // البسملة بخط الصفحة الأولى (بسملة الفاتحة) بالرسم المطبوع نفسه
              final words = widget.data.basmala.split(' ');
              final basmalaStyle = TextStyle(fontFamily: QcfFonts.family(1), fontSize: fontSize, color: palette.ink);
              return SizedBox(
                height: lineH,
                width: textW,
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      textDirection: TextDirection.rtl,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var k = 0; k < words.length; k++)
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: gap / 2),
                            child: Text(
                              words[k],
                              textDirection: TextDirection.rtl,
                              // الكلمة الثانية «ٱللَّهِ» والثالثة «ٱلرَّحْمَٰنِ» والرابعة «ٱلرَّحِيمِ»
                              style: k > 0 && widget.colorNames ? basmalaStyle.copyWith(color: red) : basmalaStyle,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            case V2LineKind.text:
              final glyphs = _glyphs(line);
              final natural = _natural(widths[i]) * scale;
              final justify = p > 2 && natural >= textW * 0.8;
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
                      children: [for (final g in glyphs) glyph(g)],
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
                      child: Text(names.join('  •  '), maxLines: 1, overflow: TextOverflow.ellipsis, style: headerStyle),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      isAr ? 'الجزء ${juzNamesAr[(juz - 1).clamp(0, 29)]}' : 'Juz ${n(juz)}',
                      style: headerStyle,
                    ),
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
                    n(p),
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: palette.ink),
                  ),
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}
