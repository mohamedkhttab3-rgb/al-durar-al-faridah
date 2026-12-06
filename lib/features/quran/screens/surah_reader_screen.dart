import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/strings.dart';
import '../../../core/services/share_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/arabic_text.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/keep_awake.dart';
import '../../../core/widgets/share_image_screen.dart';
import '../../settings/settings_controller.dart';
import '../data/mushaf_v2.dart';
import '../data/quran_models.dart';
import '../data/quran_repository.dart';
import '../utils/jalalah_highlighter.dart';
import '../widgets/mushaf_frame.dart';
import '../widgets/mushaf_page_view.dart';
import '../widgets/mushaf_v2_page_view.dart';
import '../widgets/tafsir_sheet.dart';

/// قارئ المصحف: صفحات مصحف المدينة (604 صفحة × 15 سطراً) بنفس توزيع الكلمات على الأسطر
/// في المصحف المطبوع، يُقلَّب بينها بالسحب أفقياً.
class SurahReaderScreen extends StatefulWidget {
  const SurahReaderScreen({
    super.key,
    required this.surahNumber,
    this.initialAyah,
    this.highlightInitial = false,
  });

  final int surahNumber;

  /// الآية التي يُفتح عندها (null ⇒ من بداية السورة).
  final int? initialAyah;

  /// تمييز الآية المستهدفة (عند القدوم من البحث أو العلامة المرجعية).
  final bool highlightInitial;

  @override
  State<SurahReaderScreen> createState() => _SurahReaderScreenState();
}

class _SurahReaderScreenState extends State<SurahReaderScreen> {
  late final PageController _pages;
  Timer? _saveTimer;

  Surah? _surah;
  int _page = 1; // الصفحة الظاهرة (1–604)
  AyahKey? _selected;
  AyahKey? _highlight;
  bool _userSwiped = false;
  bool _showBars = false;

  void _toggleBars() => setState(() => _showBars = !_showBars);

  @override
  void initState() {
    super.initState();
    final repo = context.read<QuranRepository>();
    _surah = repo.surah(widget.surahNumber);
    final surah = _surah;
    var start = 1;
    if (surah != null) {
      final ayah = (widget.initialAyah ?? 1).clamp(1, surah.ayahCount).toInt();
      start = repo.pageOfAyah(surah.number, ayah);
      if (widget.highlightInitial) _highlight = (surah.number, ayah);
      // فتح السورة يُعدّ موضع قراءة (إلا عند القدوم من البحث للاطلاع).
      if (!widget.highlightInitial) repo.saveLastRead(surah.number, ayah);
    }
    _page = start.clamp(1, 604).toInt();
    _pages = PageController(initialPage: _page - 1);
    // ملء الشاشة: إخفاء شريطي النظام أثناء القراءة
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _pages.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _onPageChanged(int index) {
    final repo = context.read<QuranRepository>();
    setState(() => _page = index + 1);
    if (!_userSwiped) return;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 800), () {
      if (!mounted) return;
      final first = repo.firstAyahOfPage(_page);
      if (first != null) repo.saveLastRead(first.$1, first.$2);
    });
  }

  void _jumpToPage(int page) {
    _userSwiped = true;
    _pages.animateToPage(
      (page - 1).clamp(0, 603).toInt(),
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    );
  }

  Future<void> _askPage() async {
    final s = S.of(context);
    final controller = TextEditingController();
    final value = await showDialog<int>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(s.goToPage),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          textDirection: TextDirection.ltr,
          decoration: InputDecoration(hintText: '1 – 604'),
          onSubmitted: (v) => Navigator.pop(dialog, int.tryParse(ArabicText.latinDigits(v.trim()))),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog), child: Text(s.cancel)),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, int.tryParse(ArabicText.latinDigits(controller.text.trim()))),
            child: Text(s.ok),
          ),
        ],
      ),
    );
    if (value == null || !mounted) return;
    if (value < 1 || value > 604) {
      showSnack(context, s.invalidPage);
      return;
    }
    _jumpToPage(value);
  }

  void _jumpToBookmark(QuranPosition mark) {
    final repo = context.read<QuranRepository>();
    if (repo.ayah(mark.surah, mark.ayah) == null) return;
    setState(() => _highlight = (mark.surah, mark.ayah));
    _jumpToPage(repo.pageOfAyah(mark.surah, mark.ayah));
  }

  // ───────────── قائمة الضغط المطوّل ─────────────

  Future<void> _onAyahLongPress(int surahNumber, int ayahNumber) async {
    final repo = context.read<QuranRepository>();
    final surah = repo.surah(surahNumber);
    final ayah = repo.ayah(surahNumber, ayahNumber);
    if (surah == null || ayah == null) return;
    final s = S.of(context);
    final mark = repo.bookmark;
    final isMarked = mark?.surah == surah.number && mark?.ayah == ayah.number;
    final plain = ArabicText.stripTrailingAyahNumber(ayah.text);
    final reference = s.isAr
        ? '[${surah.name}: ${ArabicText.digits(ayah.number)}]'
        : '— Surah ${surah.displayName(false)} (${surah.number}:${ayah.number})';
    final copyText = '﴿$plain﴾ $reference';

    setState(() => _selected = (surah.number, ayah.number));
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              s.surahAyah(surah.displayName(s.isAr), ayah.number),
              style: Theme.of(sheet).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.menu_book_rounded, color: AppColors.gold),
              title: Text(s.tafsirTitle),
              onTap: () => Navigator.pop(sheet, 'tafsir'),
            ),
            ListTile(
              leading: Icon(isMarked ? Icons.bookmark_remove_rounded : Icons.bookmark_add_rounded,
                  color: AppColors.gold),
              title: Text(isMarked ? s.removeBookmark : s.saveBookmark),
              onTap: () => Navigator.pop(sheet, 'mark'),
            ),
            ListTile(
              leading: const Icon(Icons.copy_rounded),
              title: Text(s.copyVerse),
              onTap: () => Navigator.pop(sheet, 'copy'),
            ),
            ListTile(
              leading: const Icon(Icons.image_rounded),
              title: Text(s.shareVerseImage),
              onTap: () => Navigator.pop(sheet, 'image'),
            ),
            ListTile(
              leading: const Icon(Icons.share_rounded),
              title: Text(s.shareAsText),
              onTap: () => Navigator.pop(sheet, 'text'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (!mounted) return;
    setState(() => _selected = null);

    switch (action) {
      case 'tafsir':
        setState(() => _selected = (surah.number, ayah.number));
        await showTafsirSheet(context, surah: surah.number, ayah: ayah.number);
        if (mounted) setState(() => _selected = null);
      case 'mark':
        if (isMarked) {
          await repo.clearBookmark();
          if (mounted) showSnack(context, s.bookmarkRemoved);
        } else {
          await repo.setBookmark(surah.number, ayah.number);
          if (mounted) showSnack(context, s.bookmarkSaved(ayah.number));
        }
      case 'copy':
        await ShareService.copy(copyText);
        if (mounted) showSnack(context, s.verseCopied);
      case 'image':
        await openShareImage(
          context,
          text: ayah.text,
          textFont: AppFonts.quran,
          header: s.allahSays,
          footer: s.surahAyah(surah.displayName(s.isAr), ayah.number),
          caption: '$copyText\n\n— ${s.appName}',
        );
      case 'text':
        await ShareService.shareText(context, '$copyText\n\n— ${s.appName}');
    }
  }

  // ───────────── البناء ─────────────

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final repo = context.watch<QuranRepository>();
    final settings = context.watch<SettingsController>();
    // خلفية المصحف المختارة (كريمي/أبيض/ليلي) — مستقلة عن وضع التطبيق
    final bgMode = settings.mushafBg(Theme.of(context).brightness);
    final dark = bgMode == 'night';
    final palette = MushafPalette.forMode(bgMode);

    if (_surah == null || repo.mushafPages.length != 604) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyDataView(title: s.surahUnavailable, message: s.dataUnavailable),
      );
    }

    final mark = repo.bookmark;
    final bookmarkKey = mark == null ? null : (mark.surah, mark.ayah);
    final onPage = repo.surahsOnPage(_page);
    final titleSurah = repo.surah(onPage.isEmpty ? _surah!.number : onPage.first) ?? _surah!;
    final v2 = repo.mushafV2;


    final readerTheme = dark ? AppTheme.dark() : AppTheme.light();
    return Theme(
      data: readerTheme,
      child: MushafPaletteScope(
        palette: palette,
        // حجم المصحف ثابت على كل الأجهزة: لا يتأثر بحجم خط النظام (سامسونج وغيرها)،
        // فتظهر الصفحة كاملة بالخط والتوزيع نفسيهما على كل الموديلات.
        child: MediaQuery.withNoTextScaling(
          child: Builder(
            builder: (context) =>
                _readerBody(context, s, repo, settings, palette, dark, bookmarkKey, mark, titleSurah, v2),
          ),
        ),
      ),
    );
  }

  Widget _readerBody(BuildContext context, S s, QuranRepository repo, SettingsController settings,
      MushafPalette palette, bool dark, AyahKey? bookmarkKey, QuranPosition? mark, Surah titleSurah, MushafV2? v2) {
    return KeepAwake(
      child: Scaffold(
        backgroundColor: palette.paper,
        body: Stack(
          children: [
            // الصفحة بملء الشاشة
            Positioned.fill(
              child: NotificationListener<UserScrollNotification>(
                onNotification: (_) {
                  _userSwiped = true;
                  return false;
                },
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: _toggleBars,
                  // المصحف يُقلَّب من اليمين لليسار دائماً (حتى في واجهة الإنجليزية).
                  child: Directionality(
                    textDirection: TextDirection.rtl,
                    child: PageView.builder(
                      controller: _pages,
                      itemCount: 604,
                      onPageChanged: _onPageChanged,
                      // مصحف المدينة بخطوط صفحاته المطبوعة إن توفرت، وإلا الخط الرقمي بنفس توزيع الأسطر.
                      itemBuilder: (context, index) {
                        // الخط الرقمي بنفس توزيع الأسطر: يُعرض إن لم يتوفر خط الصفحة المطبوع بعد
                        Widget digital(BuildContext _) => ColoredBox(
                              color: palette.paper,
                              child: Padding(
                                // بعيداً عن كاميرا الشاشة وشريط الإيماءات على كل الأجهزة
                                padding: EdgeInsets.only(
                                  top: math.max(MediaQuery.viewPaddingOf(context).top, 26),
                                  bottom: math.max(MediaQuery.viewPaddingOf(context).bottom, 10),
                                ),
                                child: MushafPageView(
                              key: ValueKey<int>(index),
                              page: repo.mushafPages[index],
                              repo: repo,
                              isAr: s.isAr,
                              fontScale: settings.fontScale,
                              highlightJalalah: settings.highlightJalalah,
                              selected: _selected,
                              highlight: _highlight,
                              bookmark: bookmarkKey,
                              onLongPress: _onAyahLongPress,
                              onTap: (_, __) => _toggleBars(),
                            ),
                              ),
                            );
                        if (v2 == null) return digital(context);
                        return MushafV2PageView(
                          key: ValueKey<String>('v2-$index'),
                          pageNumber: index + 1,
                          data: v2,
                          repo: repo,
                          fontScale: settings.fontScale,
                          colorNames: settings.highlightJalalah,
                          selected: _selected,
                          highlight: _highlight,
                          bookmark: bookmarkKey,
                          onTap: (_, __) => _toggleBars(),
                          onLongPress: _onAyahLongPress,
                          fallback: repo.mushafPages.length == 604 ? digital : null,
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
            // الشريط العلوي + السورة والجزء ورقم الصفحة: يظهر ويختفي بالضغط على الصفحة
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: IgnorePointer(
                ignoring: !_showBars,
                child: AnimatedOpacity(
                  opacity: _showBars ? 1 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: Material(
                    color: palette.paper.withAlpha(245),
                    elevation: 2,
                    child: SafeArea(
                      bottom: false,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AppBar(
                            backgroundColor: Colors.transparent,
                            elevation: 0,
                            primary: false,
                            title: Text(s.surahTitle(titleSurah.displayName(s.isAr))),
                            actions: [
                              if (mark != null)
                                IconButton(
                                  tooltip: s.bookmarkAt(mark.ayah),
                                  icon: const Icon(Icons.bookmark_rounded, color: AppColors.gold),
                                  onPressed: () => _jumpToBookmark(mark),
                                ),
                              IconButton(
                                tooltip: s.goToPage,
                                icon: const Icon(Icons.numbers_rounded),
                                onPressed: _askPage,
                              ),
                              const FontSizeButton(),
                              IconButton(
                                tooltip: settings.highlightJalalah ? s.highlightOff : s.highlightOn,
                                icon: Icon(
                                  Icons.format_color_text_rounded,
                                  color: settings.highlightJalalah
                                      ? (dark ? JalalahHighlighter.darkColor : JalalahHighlighter.lightColor)
                                      : null,
                                ),
                                onPressed: () => settings.setHighlightJalalah(!settings.highlightJalalah),
                              ),
                              PopupMenuButton<String>(
                                tooltip: s.mushafBackground,
                                icon: const Icon(Icons.palette_outlined),
                                initialValue: dark ? 'night' : settings.mushafBg(Brightness.light),
                                onSelected: settings.setMushafBg,
                                itemBuilder: (_) => [
                                  for (final (mode, label, color) in [
                                    ('cream', s.mushafBgCream, MushafPalette.light.paper),
                                    ('white', s.mushafBgWhite, MushafPalette.white.paper),
                                    ('night', s.mushafBgNight, MushafPalette.dark.paper),
                                  ])
                                    PopupMenuItem(
                                      value: mode,
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 22,
                                            height: 22,
                                            decoration: BoxDecoration(
                                              color: color,
                                              shape: BoxShape.circle,
                                              border: Border.all(color: Colors.grey),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Text(label),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    repo.surahsOnPage(_page)
                                        .map((n) => s.surahTitle(repo.surah(n)?.displayName(s.isAr) ?? ''))
                                        .join(' • '),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                ),
                                Text(
                                  s.isAr
                                      ? 'الجزء ${juzNamesAr[(repo.juzOfPage(_page) - 1).clamp(0, 29)]}'
                                      : 'Juz ${repo.juzOfPage(_page)}',
                                  style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.gold),
                                ),
                                const SizedBox(width: 12),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 1),
                                  decoration: BoxDecoration(
                                    border: Border.all(color: palette.red),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(s.n(_page), style: const TextStyle(fontWeight: FontWeight.w800)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
