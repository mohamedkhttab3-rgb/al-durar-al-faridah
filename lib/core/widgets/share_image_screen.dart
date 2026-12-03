import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../services/share_service.dart';
import '../theme/app_theme.dart';
import 'ornaments.dart';

/// يفتح شاشة معاينة «البطاقة المصوّرة» ثم يشاركها — مشتركة بين المصحف والأذكار والأحاديث.
Future<void> openShareImage(
  BuildContext context, {
  required String text,
  required String textFont,
  required String footer,
  String? header,
  String? caption,
}) {
  return Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => ShareImageScreen(
      text: text,
      textFont: textFont,
      footer: footer,
      header: header,
      caption: caption,
    ),
  ));
}

class _CardStyle {
  const _CardStyle(this.colors, this.ink, this.accent, this.pattern);
  final List<Color> colors;
  final Color ink;
  final Color accent;
  final Color pattern;
}

/// شاشة معاينة البطاقة: خلفية إسلامية هادئة بزخارف خفيفة، النص في المنتصف،
/// المصدر تحته، وشعار التطبيق واسمه في الأسفل. تُلتقط بـ RepaintBoundary بدقة عالية.
class ShareImageScreen extends StatefulWidget {
  const ShareImageScreen({
    super.key,
    required this.text,
    required this.textFont,
    required this.footer,
    this.header,
    this.caption,
  });

  final String text;
  final String textFont;
  final String footer;
  final String? header;
  final String? caption;

  @override
  State<ShareImageScreen> createState() => _ShareImageScreenState();
}

class _ShareImageScreenState extends State<ShareImageScreen> {
  final _boundaryKey = GlobalKey();
  int _style = 0;
  bool _busy = false;

  static const _styles = [
    _CardStyle([AppColors.emeraldDeep, AppColors.emerald], Colors.white, AppColors.goldSoft,
        Color(0x1FE7D3A1)),
    _CardStyle([Color(0xFFFFFBF2), Color(0xFFF1E6CC)], AppColors.ink, AppColors.emerald,
        Color(0x22C9A24B)),
    _CardStyle([Color(0xFF111827), Color(0xFF1F2937)], Color(0xFFF2EEE3), AppColors.gold,
        Color(0x1FC9A24B)),
  ];

  Future<void> _share() async {
    setState(() => _busy = true);
    try {
      await ShareService.shareBoundaryAsImage(context, _boundaryKey, caption: widget.caption);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(S.of(context).shareImageFailed)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _styles[_style];
    final len = widget.text.length;
    // نص طويل ⇒ خط أصغر حتى تبقى البطاقة مقروءة.
    final fontSize = len < 120
        ? 26.0
        : len < 300
            ? 22.0
            : len < 600
                ? 19.0
                : len < 1000
                    ? 16.5
                    : 14.5;

    return Scaffold(
      appBar: AppBar(title: Text(S.of(context).shareImageTitle)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: RepaintBoundary(
                    key: _boundaryKey,
                    child: Container(
                      width: 360,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: s.colors,
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                        ),
                        borderRadius: BorderRadius.circular(26),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(26),
                        child: CustomPaint(
                          painter: IslamicPatternPainter(color: s.pattern, cell: 46),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: OrnateFrame(
                              color: s.accent,
                              padding: const EdgeInsets.fromLTRB(18, 22, 18, 14),
                              child: _content(s, fontSize),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            _controls(),
          ],
        ),
      ),
    );
  }

  Widget _content(_CardStyle s, double fontSize) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.header != null) ...[
          Text(
            widget.header!,
            textAlign: TextAlign.center,
            style: TextStyle(color: s.accent, fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
        ],
        Text(
          widget.text,
          textAlign: TextAlign.center,
          textDirection: TextDirection.rtl, // نص الآية أو الذكر أو الحديث عربي دائماً
          style: TextStyle(
            fontFamily: widget.textFont,
            fontSize: fontSize,
            height: widget.textFont == AppFonts.quran ? 2.0 : 1.85,
            color: s.ink,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          widget.footer,
          textAlign: TextAlign.center,
          style: TextStyle(color: s.accent, fontSize: 13.5, height: 1.6, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 16),
        Container(height: 1, color: s.accent.withAlpha(90)),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(7),
              child: Image.asset('assets/images/app_icon_small.png', width: 28, height: 28),
            ),
            const SizedBox(width: 8),
            Text(
              S.of(context).appName,
              style: TextStyle(color: s.ink, fontWeight: FontWeight.w700, fontSize: 15),
            ),
          ],
        ),
      ],
    );
  }

  Widget _controls() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < _styles.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => setState(() => _style = i),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(colors: _styles[i].colors),
                        border: Border.all(
                          color: i == _style ? AppColors.gold : Colors.black26,
                          width: i == _style ? 3 : 1,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _busy ? null : _share,
              icon: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.share_rounded),
              label: Text(S.of(context).shareImageButton),
            ),
          ),
        ],
      ),
    );
  }
}
