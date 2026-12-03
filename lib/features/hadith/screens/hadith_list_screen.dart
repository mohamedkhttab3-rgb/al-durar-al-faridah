import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/data/load_status.dart';
import '../../../core/l10n/strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/ornaments.dart';
import '../../settings/settings_controller.dart';
import '../data/hadith_models.dart';
import '../data/hadith_repository.dart';
import '../widgets/hadith_actions.dart';
import 'hadith_detail_screen.dart';

/// قائمة الأحاديث: حديث اليوم، بحث، تصفية (الكل/المفضلة/الأبواب)،
/// وتحميل تدريجي (25 حديثاً في كل دفعة عند الاقتراب من نهاية القائمة).
class HadithListScreen extends StatefulWidget {
  const HadithListScreen({super.key});

  @override
  State<HadithListScreen> createState() => _HadithListScreenState();
}

class _HadithListScreenState extends State<HadithListScreen> {
  static const _pageSize = 25;

  final _scroll = ScrollController();
  final _searchCtrl = TextEditingController();
  String _query = '';
  bool _favoritesOnly = false;
  String? _chapter;
  int _visible = _pageSize;
  int _resultCount = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_maybeLoadMore);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _maybeLoadMore() {
    if (!_scroll.hasClients) return;
    final p = _scroll.position;
    if (p.pixels > p.maxScrollExtent - 600 && _visible < _resultCount) {
      setState(() => _visible += _pageSize);
    }
  }

  void _resetPaging() => _visible = _pageSize;

  void _open(Hadith h) => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => HadithDetailScreen(hadith: h)),
      );

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<HadithRepository>();
    final s = S.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(s.propheticHadith),
        actions: const [FontSizeButton(), ThemeToggleButton()],
      ),
      body: switch (repo.status) {
        LoadStatus.loading => LoadingView(label: s.loadingHadith),
        LoadStatus.empty => EmptyDataView(title: s.hadithMissing, message: s.hadithMissingHint),
        LoadStatus.error => EmptyDataView(
            title: s.hadithError,
            message: s.hadithMissingHint,
            error: repo.error,
          ),
        LoadStatus.ready => ReadableWidth(child: _content(repo)),
      },
    );
  }

  Widget _content(HadithRepository repo) {
    final results = repo.filter(chapter: _chapter, favoritesOnly: _favoritesOnly, query: _query);
    _resultCount = results.length;
    final shown = math.min(_visible, results.length);
    final scale = context.select<SettingsController, double>((st) => st.fontScale);
    final s = S.of(context);
    final today = repo.hadithOfTheDay;

    return CustomScrollView(
      controller: _scroll,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        if (today != null && _query.isEmpty)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            sliver: SliverToBoxAdapter(
              child: _HadithOfDayCard(hadith: today, onOpen: () => _open(today)),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          sliver: SliverToBoxAdapter(
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() {
                _query = v;
                _resetPaging();
              }),
              decoration: InputDecoration(
                hintText: s.searchHadithHint,
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => setState(() {
                          _searchCtrl.clear();
                          _query = '';
                          _resetPaging();
                        }),
                      ),
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          sliver: SliverToBoxAdapter(
            child: SegmentedButton<bool>(
              segments: [
                ButtonSegment(value: false, label: Text(s.allHadith), icon: const Icon(Icons.list_rounded)),
                ButtonSegment(
                  value: true,
                  label: Text(s.favoritesCount(repo.favoritesCount)),
                  icon: const Icon(Icons.favorite_rounded),
                ),
              ],
              selected: {_favoritesOnly},
              onSelectionChanged: (s) => setState(() {
                _favoritesOnly = s.first;
                _resetPaging();
              }),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                _chip(s.allChapters, _chapter == null, () => _chapter = null),
                for (final c in repo.chapters)
                  _chip(s.isAr ? c : (repo.chapterEn[c] ?? c), _chapter == c, () => _chapter = c),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 2, 20, 8),
          sliver: SliverToBoxAdapter(
            child: Text(
              results.isEmpty
                  ? (_favoritesOnly ? s.noFavorites : s.noHadithResults)
                  : s.hadithCount(results.length),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverList.builder(
            itemCount: shown + (shown < results.length ? 1 : 0),
            itemBuilder: (context, i) {
              if (i >= shown) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final h = results[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _HadithTile(
                  hadith: h,
                  fontScale: scale,
                  favorite: repo.isFavorite(h),
                  onToggleFavorite: () => repo.toggleFavorite(h),
                  onOpen: () => _open(h),
                ),
              );
            },
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }

  Widget _chip(String label, bool selected, VoidCallback apply) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() {
          apply();
          _resetPaging();
        }),
      ),
    );
  }
}

/// بطاقة «حديث اليوم» — تتجدد كل يوم، مع زر مشاركة سريع.
class _HadithOfDayCard extends StatelessWidget {
  const _HadithOfDayCard({required this.hadith, required this.onOpen});

  final Hadith hadith;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onOpen,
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
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.auto_awesome_rounded, color: AppColors.gold, size: 20),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          s.hadithOfTheDay,
                          style: const TextStyle(color: AppColors.goldSoft, fontWeight: FontWeight.w700, fontSize: 16),
                        ),
                      ),
                      IconButton(
                        tooltip: s.shareAsImage,
                        icon: const Icon(Icons.image_outlined, color: Colors.white),
                        onPressed: () => HadithActions.shareImage(context, hadith),
                      ),
                      IconButton(
                        tooltip: s.share,
                        icon: const Icon(Icons.share_rounded, color: Colors.white),
                        onPressed: () => HadithActions.shareText(context, hadith),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: Text(
                      hadith.text,
                      maxLines: s.isAr ? 5 : 3,
                      overflow: TextOverflow.ellipsis,
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(
                        fontFamily: AppFonts.reading,
                        color: Colors.white,
                        fontSize: 18,
                        height: 1.8,
                      ),
                    ),
                  ),
                  if (!s.isAr && hadith.textEn.isNotEmpty)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8, top: 6),
                      child: Text(
                        hadith.textEn,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        textDirection: TextDirection.ltr,
                        style: TextStyle(color: Colors.white.withAlpha(220), fontSize: 14, height: 1.6),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Text(
                    hadith.sourceLabel(s.isAr),
                    style: const TextStyle(color: AppColors.goldSoft, fontSize: 12.5),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HadithTile extends StatelessWidget {
  const _HadithTile({
    required this.hadith,
    required this.fontScale,
    required this.favorite,
    required this.onToggleFavorite,
    required this.onOpen,
  });

  final Hadith hadith;
  final double fontScale;
  final bool favorite;
  final VoidCallback onToggleFavorite;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = S.of(context);
    final header = s.isAr
        ? (hadith.narratorPhrase.isNotEmpty ? hadith.narratorPhrase : hadith.chapter)
        : (hadith.narratorEn.isNotEmpty ? hadith.narratorEn : hadith.chapterLabel(false));
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onOpen,
      child: Ink(
        padding: const EdgeInsets.fromLTRB(14, 8, 6, 12),
        decoration: cardDecoration(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                NumberBadge(s.n(hadith.id), size: 38),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    header,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.w700, color: theme.colorScheme.primary),
                  ),
                ),
                IconButton(
                  tooltip: favorite ? s.removeFavorite : s.addFavorite,
                  icon: Icon(
                    favorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    color: favorite ? Colors.redAccent : null,
                  ),
                  onPressed: onToggleFavorite,
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: Text(
                hadith.text,
                maxLines: s.isAr ? 4 : 2,
                overflow: TextOverflow.ellipsis,
                textDirection: TextDirection.rtl,
                style: TextStyle(fontFamily: AppFonts.reading, fontSize: 18 * fontScale, height: 1.8),
              ),
            ),
            if (!s.isAr && hadith.textEn.isNotEmpty)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8, top: 4),
                child: Text(
                  hadith.textEn,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(fontSize: 14.5 * fontScale, height: 1.6),
                ),
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withAlpha(22),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    hadith.sourceLabel(s.isAr),
                    style: TextStyle(fontSize: 12, color: theme.colorScheme.primary, fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    hadith.chapterLabel(s.isAr),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
