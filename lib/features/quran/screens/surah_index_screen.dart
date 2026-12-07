import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/data/load_status.dart';
import '../../../core/l10n/strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/arabic_text.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/ornaments.dart';
import '../data/mushaf_v2.dart';
import '../data/quran_models.dart';
import '../data/quran_repository.dart';
import '../widgets/quran_widgets.dart';
import 'surah_reader_screen.dart';

/// فهرس السور + البحث في أسماء السور ونص الآيات + متابعة القراءة.
class SurahIndexScreen extends StatefulWidget {
  const SurahIndexScreen({super.key});

  @override
  State<SurahIndexScreen> createState() => _SurahIndexScreenState();
}

class _SurahIndexScreenState extends State<SurahIndexScreen> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  String _query = '';
  List<Surah> _surahHits = const [];
  List<Ayah> _ayahHits = const [];

  static const _ayahLimit = 300;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      if (!mounted) return;
      final repo = context.read<QuranRepository>();
      final q = ArabicText.normalize(value);
      setState(() {
        _query = q;
        if (q.isEmpty) {
          _surahHits = const [];
          _ayahHits = const [];
        } else {
          final number = int.tryParse(value.trim());
          final latin = ArabicText.latinKey(value);
          _surahHits = repo.surahs
              .where((s) =>
                  ArabicText.normalize(s.name).contains(q) ||
                  (latin.length >= 2 && s.latinKey.contains(latin)) ||
                  s.number == number)
              .toList();
          _ayahHits = repo.search(value, limit: _ayahLimit);
        }
      });
    });
  }

  void _clearSearch() {
    _searchCtrl.clear();
    _onQueryChanged('');
    FocusScope.of(context).unfocus();
  }

  void _open(int surah, {int? ayah, bool highlight = false}) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => SurahReaderScreen(
        surahNumber: surah,
        initialAyah: ayah,
        highlightInitial: highlight,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<QuranRepository>();
    final s = S.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(s.holyQuran),
        actions: const [ThemeToggleButton()],
      ),
      body: switch (repo.status) {
        LoadStatus.loading => LoadingView(label: s.loadingQuran),
        LoadStatus.empty => EmptyDataView(
            title: s.quranMissing,
            message: s.quranMissingHint,
            icon: Icons.menu_book_outlined,
          ),
        LoadStatus.error => EmptyDataView(
            title: s.quranError,
            message: s.quranMissingHint,
            error: repo.error,
          ),
        LoadStatus.ready => ReadableWidth(child: _content(repo)),
      },
    );
  }

  Widget _content(QuranRepository repo) {
    final s = S.of(context);
    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          sliver: SliverToBoxAdapter(
            child: TextField(
              controller: _searchCtrl,
              onChanged: _onQueryChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: s.searchQuranHint,
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchCtrl.text.isEmpty
                    ? null
                    : IconButton(icon: const Icon(Icons.close_rounded), onPressed: _clearSearch),
              ),
            ),
          ),
        ),
        if (_query.isEmpty) ..._indexSlivers(repo) else ..._searchSlivers(repo),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }

  // ───────────── الفهرس ─────────────

  List<Widget> _indexSlivers(QuranRepository repo) {
    final s = S.of(context);
    final last = repo.lastRead;
    final mark = repo.bookmark;
    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverToBoxAdapter(child: _continueCard(repo, last)),
      ),
      // الخطوط مضمّنة في التطبيق: لا حاجة لبطاقة التحميل
      if (!kIsWeb && repo.mushafV2 != null && !kUseQcfPageFonts)
        const SliverPadding(
          padding: EdgeInsets.fromLTRB(16, 10, 16, 0),
          sliver: SliverToBoxAdapter(child: _MushafDownloadCard()),
        ),
      if (mark != null && repo.surah(mark.surah) != null)
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          sliver: SliverToBoxAdapter(
            child: Material(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(16),
              child: ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                leading: const Icon(Icons.bookmark_rounded, color: AppColors.gold),
                title: Text(s.bookmark),
                subtitle: Text(s.surahAyah(repo.surah(mark.surah)!.displayName(s.isAr), mark.ayah)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _open(mark.surah, ayah: mark.ayah, highlight: true),
              ),
            ),
          ),
        ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        sliver: SliverToBoxAdapter(child: SectionTitle(s.surahIndex)),
      ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        sliver: SliverList.builder(
          itemCount: repo.surahs.length,
          itemBuilder: (context, i) => _SurahTile(
            surah: repo.surahs[i],
            onTap: () => _open(repo.surahs[i].number),
          ),
        ),
      ),
    ];
  }

  Widget _continueCard(QuranRepository repo, QuranPosition? last) {
    final s = S.of(context);
    final surah = repo.surah(last?.surah ?? 1)!;
    final ayahNo = (last?.ayah ?? 1).clamp(1, surah.ayahCount).toInt();
    final page = repo.pageOfAyah(surah.number, ayahNo);

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => _open(surah.number, ayah: last == null ? null : ayahNo),
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            colors: [AppColors.emeraldDeep, AppColors.emerald],
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: CustomPaint(
            painter: const IslamicPatternPainter(color: Color(0x1AE7D3A1), cell: 44),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.gold.withAlpha(50),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(Icons.auto_stories_rounded, color: AppColors.goldSoft, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          last == null ? s.startReading : s.continueReading,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          last == null
                              ? s.fromFatiha
                              : s.surahAyahPage(surah.displayName(s.isAr), ayahNo, page),
                          style: const TextStyle(color: AppColors.goldSoft, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.play_circle_fill_rounded, color: AppColors.gold, size: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ───────────── نتائج البحث ─────────────

  List<Widget> _searchSlivers(QuranRepository repo) {
    final s = S.of(context);
    if (_query.length < 2 && _surahHits.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(s.typeTwoLetters, textAlign: TextAlign.center),
          ),
        ),
      ];
    }
    final theme = Theme.of(context);
    return [
      if (_surahHits.isNotEmpty) ...[
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          sliver: SliverToBoxAdapter(child: SectionTitle(s.surahs)),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          sliver: SliverList.builder(
            itemCount: _surahHits.length,
            itemBuilder: (_, i) => _SurahTile(
              surah: _surahHits[i],
              onTap: () => _open(_surahHits[i].number),
            ),
          ),
        ),
      ],
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        sliver: SliverToBoxAdapter(
          child: SectionTitle(
            _ayahHits.length >= _ayahLimit ? s.versesFirst(_ayahLimit) : s.versesCount(_ayahHits.length),
          ),
        ),
      ),
      if (_ayahHits.isEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(s.noResults, textAlign: TextAlign.center),
          ),
        )
      else
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverList.separated(
            itemCount: _ayahHits.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final a = _ayahHits[i];
              final surah = repo.surah(a.surah)!;
              return InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => _open(a.surah, ayah: a.number, highlight: true),
                child: Ink(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                  decoration: cardDecoration(context),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        a.text,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                          fontFamily: AppFonts.quran,
                          fontSize: 21,
                          height: 1.9,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      Text(
                        s.surahAyahPage(surah.displayName(s.isAr), a.number, a.page),
                        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.primary),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
    ];
  }
}

class _SurahTile extends StatelessWidget {
  const _SurahTile({required this.surah, required this.onTap});

  final Surah surah;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = S.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: Row(
          children: [
            StarNumber(surah.number),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    surah.displayName(s.isAr),
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                  Text(
                    s.isAr
                        ? '${s.revelation(surah.isMeccan)} • ${s.ayahs(surah.ayahCount)}'
                        : '${surah.name} • ${s.revelation(surah.isMeccan)} • ${s.ayahs(surah.ayahCount)}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Text(
              s.pageShort(surah.startPage),
              style: theme.textTheme.bodySmall?.copyWith(color: AppColors.gold, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}


/// تنزيل خطوط مصحف المدينة كاملة للقراءة دون إنترنت. يختفي بعد اكتمال التنزيل.
class _MushafDownloadCard extends StatefulWidget {
  const _MushafDownloadCard();

  @override
  State<_MushafDownloadCard> createState() => _MushafDownloadCardState();
}

class _MushafDownloadCardState extends State<_MushafDownloadCard> {
  final _d = QcfDownloader.instance;

  @override
  void initState() {
    super.initState();
    _d.addListener(_changed);
    _d.check();
    QcfFonts.manifest().then((_) => _changed());
  }

  @override
  void dispose() {
    _d.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    if (_d.complete) return const SizedBox.shrink();
    final mb = (QcfFonts.totalBytes / 1048576).round();
    return Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.download_for_offline_rounded, color: AppColors.gold),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(s.mushafDownloadTitle, style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              _d.failed ? s.mushafDownloadFailed : s.mushafDownloadDesc(mb),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.6),
            ),
            const SizedBox(height: 10),
            if (_d.running) ...[
              LinearProgressIndicator(value: _d.progress, minHeight: 6, borderRadius: BorderRadius.circular(6)),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(child: Text(s.mushafDownloadProgress(_d.saved, QcfDownloader.pages))),
                  TextButton(onPressed: _d.cancel, child: Text(s.cancel)),
                ],
              ),
            ] else
              FilledButton.icon(
                onPressed: _d.start,
                icon: const Icon(Icons.download_rounded),
                label: Text(_d.saved > 0
                    ? s.mushafDownloadResume(_d.saved, QcfDownloader.pages)
                    : s.mushafDownloadButton),
              ),
          ],
        ),
      ),
    );
  }
}
