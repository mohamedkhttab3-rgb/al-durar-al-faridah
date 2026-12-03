import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/strings.dart';
import '../../../core/services/share_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/arabic_text.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/keep_awake.dart';
import '../../../core/widgets/share_image_screen.dart';
import '../../settings/settings_controller.dart';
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
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _pages.dispose();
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
    final dark = Theme.of(context).brightness == Brightness.dark;
    final palette = MushafPalette.of(Theme.of(context).brightness);
    final s = S.of(context);
    final repo = context.watch<QuranRepository>();
    final settings = context.watch<SettingsController>();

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
    void onTap(int surah, int ayah) {
      setState(() => _selected = (surah, ayah));
      showTafsirSheet(context, surah: surah, ayah: ayah).whenComplete(() {
        if (mounted) setState(() => _selected = null);
      });
    }

    return KeepAwake(
      child: Scaffold(
        backgroundColor: palette.paper,
        appBar: AppBar(
          backgroundColor: palette.paper,
          title: Text(s.surahTitle(titleSurah.displayName(s.isAr))),
          actions: [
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
            const ThemeToggleButton(),
          ],
        ),
        body: NotificationListener<UserScrollNotification>(
          onNotification: (_) {
            _userSwiped = true;
            return false;
          },
          // المصحف يُقلَّب من اليمين لليسار دائماً (حتى في واجهة الإنجليزية).
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: PageView.builder(
              controller: _pages,
              itemCount: 604,
              onPageChanged: _onPageChanged,
              // مصحف المدينة بخطوط صفحاته المطبوعة إن توفرت، وإلا الخط الرقمي بنفس توزيع الأسطر.
              itemBuilder: (context, index) => v2 != null
                  ? MushafV2PageView(
                      key: ValueKey<String>('v2-$index'),
                      pageNumber: index + 1,
                      data: v2,
                      repo: repo,
                      isAr: s.isAr,
                      fontScale: settings.fontScale,
                      colorNames: settings.highlightJalalah,
                      selected: _selected,
                      highlight: _highlight,
                      bookmark: bookmarkKey,
                      onTap: onTap,
                      onLongPress: _onAyahLongPress,
                    )
                  : MushafPageView(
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
                      onTap: onTap,
                    ),
            ),
          ),
        ),
        bottomNavigationBar: _ReaderBottomBar(
          juz: repo.juzOfPage(_page),
          page: _page,
          bookmark: mark,
          onGoToBookmark: mark == null ? null : () => _jumpToBookmark(mark),
        ),
      ),
    );
  }
}

class _ReaderBottomBar extends StatelessWidget {
  const _ReaderBottomBar({
    required this.juz,
    required this.page,
    required this.bookmark,
    required this.onGoToBookmark,
  });

  final int juz;
  final int page;
  final QuranPosition? bookmark;
  final VoidCallback? onGoToBookmark;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final s = S.of(context);
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF1E1E1E) : Colors.white,
          borderRadius: BorderRadius.circular(30),
          boxShadow: [BoxShadow(color: Colors.black.withAlpha(20), blurRadius: 10)],
        ),
        child: Row(
          children: [
            const Icon(Icons.auto_stories_outlined, size: 20, color: AppColors.gold),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                s.juzPage(juz, page),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            if (onGoToBookmark != null)
              TextButton.icon(
                onPressed: onGoToBookmark,
                icon: const Icon(Icons.bookmark_rounded, size: 18, color: AppColors.gold),
                label: Text(s.bookmarkAt(bookmark!.ayah)),
              ),
          ],
        ),
      ),
    );
  }
}
