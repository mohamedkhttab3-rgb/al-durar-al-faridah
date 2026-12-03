import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import '../../../core/l10n/strings.dart';
import '../../../core/services/share_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/arabic_text.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/keep_awake.dart';
import '../../../core/widgets/ornaments.dart';
import '../../../core/widgets/share_image_screen.dart';
import '../../settings/settings_controller.dart';
import '../data/quran_models.dart';
import '../data/quran_repository.dart';
import '../utils/jalalah_highlighter.dart';
import '../widgets/quran_widgets.dart';

/// شاشة قراءة السورة: الآيات متتابعة بنظام صفحات مصحف المدينة،
/// تُبنى الصفحات عند التمرير فقط (ScrollablePositionedList).
class SurahReaderScreen extends StatefulWidget {
  const SurahReaderScreen({
    super.key,
    required this.surahNumber,
    this.initialAyah,
    this.highlightInitial = false,
  });

  final int surahNumber;

  /// الآية التي يُفتح عندها (null ⇒ من البداية).
  final int? initialAyah;

  /// تمييز الآية المستهدفة (عند القدوم من البحث أو العلامة المرجعية).
  final bool highlightInitial;

  @override
  State<SurahReaderScreen> createState() => _SurahReaderScreenState();
}

class _SurahReaderScreenState extends State<SurahReaderScreen> {
  final _itemScroll = ItemScrollController();
  final _positions = ItemPositionsListener.create();
  Timer? _saveTimer;

  Surah? _surah;
  List<List<Ayah>> _pages = const [];
  int _currentPage = 0; // فهرس الصفحة الظاهرة داخل _pages
  int? _selectedAyah; // الآية المضغوط عليها حالياً
  int? _highlightAyah;

  @override
  void initState() {
    super.initState();
    final repo = context.read<QuranRepository>();
    _surah = repo.surah(widget.surahNumber);
    final surah = _surah;
    if (surah == null) return;

    _pages = _groupByPage(surah.ayahs);
    final startAyah = (widget.initialAyah ?? 1).clamp(1, surah.ayahCount).toInt();
    _currentPage = _pageIndexOf(startAyah);
    if (widget.highlightInitial) _highlightAyah = startAyah;
    _positions.itemPositions.addListener(_onPositionsChanged);

    // فتح السورة يُعدّ موضع قراءة (إلا عند القدوم من البحث للاطلاع).
    if (!widget.highlightInitial) {
      repo.saveLastRead(surah.number, startAyah);
    }
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _positions.itemPositions.removeListener(_onPositionsChanged);
    super.dispose();
  }

  static List<List<Ayah>> _groupByPage(List<Ayah> ayahs) {
    final pages = <List<Ayah>>[];
    for (final a in ayahs) {
      if (pages.isEmpty || pages.last.first.page != a.page) {
        pages.add(<Ayah>[a]);
      } else {
        pages.last.add(a);
      }
    }
    return pages;
  }

  int _pageIndexOf(int ayah) {
    for (var i = 0; i < _pages.length; i++) {
      if (_pages[i].any((a) => a.number == ayah)) return i;
    }
    return 0;
  }

  /// العناصر: 0 = رأس السورة، 1..n = الصفحات، الأخير = أزرار السورة السابقة/التالية.
  int get _itemCount => _pages.length + 2;

  int get _initialIndex {
    final ayah = widget.initialAyah;
    if (ayah == null || ayah <= 1) return 0;
    final page = _pageIndexOf(ayah);
    return page == 0 ? 0 : page + 1;
  }

  bool _userScrolled = false;

  void _onPositionsChanged() {
    final positions = _positions.itemPositions.value
        .where((p) => p.itemTrailingEdge > 0.08)
        .toList()
      ..sort((a, b) => a.index.compareTo(b.index));
    if (positions.isEmpty || _pages.isEmpty) return;

    final index = positions.first.index;
    final page = (index - 1).clamp(0, _pages.length - 1).toInt();
    if (page != _currentPage && mounted) setState(() => _currentPage = page);

    if (!_userScrolled) return;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 800), () {
      if (!mounted || _surah == null) return;
      final ayah = index <= 0 ? 1 : _pages[page].first.number;
      context.read<QuranRepository>().saveLastRead(_surah!.number, ayah);
    });
  }

  void _jumpToAyah(int ayah) {
    final page = _pageIndexOf(ayah);
    _itemScroll.scrollTo(
      index: page == 0 ? 0 : page + 1,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeInOut,
    );
    setState(() => _highlightAyah = ayah);
  }

  // ───────────── قائمة الضغط المطوّل ─────────────

  Future<void> _onAyahLongPress(Ayah ayah) async {
    final surah = _surah!;
    final s = S.of(context);
    final repo = context.read<QuranRepository>();
    final mark = repo.bookmark;
    final isMarked = mark?.surah == surah.number && mark?.ayah == ayah.number;
    final plain = ArabicText.stripTrailingAyahNumber(ayah.text);
    final reference = s.isAr
        ? '[${surah.name}: ${ArabicText.digits(ayah.number)}]'
        : '— Surah ${surah.displayName(false)} (${surah.number}:${ayah.number})';
    final copyText = '﴿$plain﴾ $reference';

    setState(() => _selectedAyah = ayah.number);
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
    setState(() => _selectedAyah = null);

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
    final surah = _surah;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final paper = dark ? AppColors.mushafNight : AppColors.mushafPaper;

    final s = S.of(context);
    if (surah == null) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyDataView(title: s.surahUnavailable, message: s.dataUnavailable),
      );
    }

    final settings = context.watch<SettingsController>();
    final repo = context.watch<QuranRepository>();
    final mark = repo.bookmark;
    final bookmarkHere = mark != null && mark.surah == surah.number ? mark.ayah : null;
    final page = _pages.isEmpty ? null : _pages[_currentPage].first;

    return KeepAwake(
      child: Scaffold(
        backgroundColor: paper,
        appBar: AppBar(
          backgroundColor: paper,
          title: Text(s.surahTitle(surah.displayName(s.isAr))),
          actions: [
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
            _userScrolled = true;
            return false;
          },
          child: ReadableWidth(
            child: ScrollablePositionedList.builder(
              itemScrollController: _itemScroll,
              itemPositionsListener: _positions,
              initialScrollIndex: _initialIndex,
              itemCount: _itemCount,
              padding: const EdgeInsets.only(bottom: 24),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return SurahHeader(
                    surah: surah,
                    basmala: repo.showsBasmalaHeader(surah) ? repo.basmala : null,
                    fontScale: settings.fontScale,
                    highlightJalalah: settings.highlightJalalah,
                  );
                }
                if (index == _itemCount - 1) return _SurahNavigation(surah: surah);
                return _MushafPage(
                  key: ValueKey<int>(_pages[index - 1].first.number),
                  ayahs: _pages[index - 1],
                  fontScale: settings.fontScale,
                  highlightJalalah: settings.highlightJalalah,
                  selectedAyah: _selectedAyah,
                  highlightAyah: _highlightAyah,
                  bookmarkAyah: bookmarkHere,
                  onLongPress: _onAyahLongPress,
                );
              },
            ),
          ),
        ),
        bottomNavigationBar: page == null
            ? null
            : _ReaderBottomBar(
                juz: page.juz,
                page: page.page,
                bookmarkAyah: bookmarkHere,
                onGoToBookmark: bookmarkHere == null ? null : () => _jumpToAyah(bookmarkHere),
              ),
      ),
    );
  }
}

/// صفحة من المصحف: آيات الصفحة متتابعة في فقرة واحدة، ورقم الآية يرسمه خط المصحف
/// داخل زخرفته الدائرية في آخر كل آية.
class _MushafPage extends StatefulWidget {
  const _MushafPage({
    super.key,
    required this.ayahs,
    required this.fontScale,
    required this.highlightJalalah,
    required this.selectedAyah,
    required this.highlightAyah,
    required this.bookmarkAyah,
    required this.onLongPress,
  });

  final List<Ayah> ayahs;
  final double fontScale;
  final bool highlightJalalah;
  final int? selectedAyah;
  final int? highlightAyah;
  final int? bookmarkAyah;
  final ValueChanged<Ayah> onLongPress;

  @override
  State<_MushafPage> createState() => _MushafPageState();
}

class _MushafPageState extends State<_MushafPage> {
  final Map<int, LongPressGestureRecognizer> _recognizers = {};

  LongPressGestureRecognizer _recognizerFor(Ayah ayah) {
    return _recognizers.putIfAbsent(
      ayah.number,
      () => LongPressGestureRecognizer()..onLongPress = () => widget.onLongPress(ayah),
    );
  }

  @override
  void dispose() {
    for (final r in _recognizers.values) {
      r.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final ink = dark ? AppColors.mushafInkNight : AppColors.ink;
    final base = TextStyle(
      fontFamily: AppFonts.quran,
      fontSize: 25 * widget.fontScale,
      height: 2.05,
      color: ink,
    );

    final spans = <InlineSpan>[];
    for (final a in widget.ayahs) {
      Color? background;
      if (a.number == widget.selectedAyah) {
        background = AppColors.gold.withAlpha(dark ? 80 : 70);
      } else if (a.number == widget.highlightAyah) {
        background = AppColors.gold.withAlpha(dark ? 55 : 45);
      } else if (a.number == widget.bookmarkAyah) {
        background = theme.colorScheme.primary.withAlpha(dark ? 45 : 28);
      }
      spans.add(JalalahHighlighter.build(
        a.text,
        style: background == null ? base : base.copyWith(backgroundColor: background),
        brightness: theme.brightness,
        enabled: widget.highlightJalalah,
        recognizer: _recognizerFor(a),
      ));
      spans.add(const TextSpan(text: ' '));
    }

    final first = widget.ayahs.first;
    final lineColor = AppColors.gold.withAlpha(110);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text.rich(
            TextSpan(style: base, children: spans),
            textAlign: TextAlign.justify,
            textDirection: TextDirection.rtl,
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(child: Divider(color: lineColor)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  ArabicText.digits(first.page),
                  style: TextStyle(color: AppColors.gold, fontWeight: FontWeight.w700, fontSize: 13),
                ),
              ),
              Expanded(child: Divider(color: lineColor)),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReaderBottomBar extends StatelessWidget {
  const _ReaderBottomBar({
    required this.juz,
    required this.page,
    required this.bookmarkAyah,
    required this.onGoToBookmark,
  });

  final int juz;
  final int page;
  final int? bookmarkAyah;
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
                label: Text(s.bookmarkAt(bookmarkAyah!)),
              ),
          ],
        ),
      ),
    );
  }
}

class _SurahNavigation extends StatelessWidget {
  const _SurahNavigation({required this.surah});

  final Surah surah;

  void _go(BuildContext context, int number) {
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
      builder: (_) => SurahReaderScreen(surahNumber: number),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.read<QuranRepository>();
    final s = S.of(context);
    final prev = repo.surah(surah.number - 1);
    final next = repo.surah(surah.number + 1);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        children: [
          if (prev != null)
            Expanded(
              child: OutlinedButton(
                onPressed: () => _go(context, prev.number),
                child: Text(s.previousSurah(prev.displayName(s.isAr)), overflow: TextOverflow.ellipsis),
              ),
            ),
          if (prev != null && next != null) const SizedBox(width: 10),
          if (next != null)
            Expanded(
              child: FilledButton(
                onPressed: () => _go(context, next.number),
                child: Text(s.nextSurah(next.displayName(s.isAr)), overflow: TextOverflow.ellipsis),
              ),
            ),
        ],
      ),
    );
  }
}
