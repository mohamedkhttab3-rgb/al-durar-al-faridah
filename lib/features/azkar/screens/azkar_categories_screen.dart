import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/data/load_status.dart';
import '../../../core/l10n/strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/ornaments.dart';
import '../../tasbih/tasbih_controller.dart';
import '../../tasbih/tasbih_screen.dart';
import '../data/azkar_models.dart';
import '../data/azkar_repository.dart';
import 'azkar_reader_screen.dart';
import 'reminder_settings_screen.dart';

/// أقسام الأذكار: بطاقات الصباح والمساء وبعد الصلاة والنوم والسبحة،
/// ثم جميع أبواب «حصن المسلم» مع بحث.
class AzkarCategoriesScreen extends StatefulWidget {
  const AzkarCategoriesScreen({super.key});

  @override
  State<AzkarCategoriesScreen> createState() => _AzkarCategoriesScreenState();
}

class _AzkarCategoriesScreenState extends State<AzkarCategoriesScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  bool _favTab = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openSession(AzkarSession s) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => AzkarReaderScreen(session: s)));
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<AzkarRepository>();
    final s = S.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(s.azkarTitle),
        actions: [
          IconButton(
            tooltip: s.azkarReminders,
            icon: const Icon(Icons.notifications_active_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const ReminderSettingsScreen()),
            ),
          ),
          const ThemeToggleButton(),
        ],
      ),
      body: switch (repo.status) {
        LoadStatus.loading => LoadingView(label: s.loadingAzkar),
        LoadStatus.empty => EmptyDataView(title: s.azkarMissing, message: s.azkarMissingHint),
        LoadStatus.error => EmptyDataView(
            title: s.azkarError,
            message: s.azkarMissingHint,
            error: repo.error,
          ),
        LoadStatus.ready => ReadableWidth(child: _content(repo)),
      },
    );
  }

  Widget _content(AzkarRepository repo) {
    final s = S.of(context);
    final sessions = [repo.morning, repo.evening, repo.afterPrayer, repo.sleep]
        .whereType<AzkarSession>()
        .toList();
    // جميع الأبواب مرتبة برقم الباب في كتاب حصن المسلم
    final chapters = [...repo.categories]..sort((a, b) => a.id.compareTo(b.id));
    final width = MediaQuery.sizeOf(context).width;

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: width >= 600 ? 3 : 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              mainAxisExtent: 168,
            ),
            delegate: SliverChildListDelegate([
              for (final session in sessions)
                _SessionCard(
                  session: session,
                  progress: repo.completion(session),
                  onOpen: () => _openSession(session),
                  onReset: () async {
                    await repo.resetProgress(session);
                    if (mounted) showSnack(context, s.wasReset(session.title(s)));
                  },
                ),
              const _TasbihCard(),
            ]),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          sliver: SliverToBoxAdapter(
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: s.azkarSearchHint,
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      ),
              ),
            ),
          ),
        ),
        if (_query.trim().isEmpty) ...[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
            sliver: SliverToBoxAdapter(
              child: SegmentedButton<bool>(
                segments: [
                  ButtonSegment(value: false, label: Text(s.allChaptersTab), icon: const Icon(Icons.list_rounded)),
                  ButtonSegment(value: true, label: Text(s.favoritesTab), icon: const Icon(Icons.favorite_rounded)),
                ],
                selected: {_favTab},
                onSelectionChanged: (v) => setState(() => _favTab = v.first),
              ),
            ),
          ),
          if (!_favTab) _chapterList(repo, chapters) else ..._favorites(repo),
        ] else
          ..._results(repo),
        const SliverToBoxAdapter(child: SizedBox(height: 28)),
      ],
    );
  }

  Widget _chapterTile(AzkarRepository repo, ZikrCategory c) {
    final s = S.of(context);
    final session = repo.sessionFor(c);
    final p = repo.completion(session);
    final fav = repo.isFavChapter(c);
    return ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      leading: NumberBadge(s.n(c.id)),
      title: Text(c.displayTitle(s.isAr)),
      subtitle: Text(
        p > 0 ? '${s.adhkarCount(c.items.length)} • ${s.pct(p)}' : s.adhkarCount(c.items.length),
      ),
      trailing: IconButton(
        tooltip: fav ? s.removeFromFavorites : s.addToFavorites,
        icon: Icon(
          fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          color: fav ? Colors.red.shade400 : null,
        ),
        onPressed: () => repo.toggleFavChapter(c),
      ),
      onTap: () => _openSession(session),
    );
  }

  Widget _chapterList(AzkarRepository repo, List<ZikrCategory> chapters) => SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        sliver: SliverList.builder(
          itemCount: chapters.length,
          itemBuilder: (context, i) => _chapterTile(repo, chapters[i]),
        ),
      );

  Widget _zikrTile(AzkarRepository repo, ZikrCategory c, int i) {
    final s = S.of(context);
    final z = c.items[i];
    return ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      leading: const Icon(Icons.format_quote_rounded, color: AppColors.gold),
      title: Text(
        z.text,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textDirection: TextDirection.rtl,
        style: const TextStyle(fontFamily: AppFonts.reading, fontSize: 17, height: 1.6),
      ),
      subtitle: Text(c.displayTitle(s.isAr), maxLines: 1, overflow: TextOverflow.ellipsis),
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => AzkarReaderScreen(session: repo.sessionFor(c), initialIndex: i),
      )),
    );
  }

  List<Widget> _favorites(AzkarRepository repo) {
    final s = S.of(context);
    final chapters = repo.favoriteChapters;
    final items = repo.favoriteItems;
    if (chapters.isEmpty && items.isEmpty) {
      return [
        SliverPadding(
          padding: const EdgeInsets.all(28),
          sliver: SliverToBoxAdapter(child: Text(s.noAzkarFavorites, textAlign: TextAlign.center)),
        ),
      ];
    }
    return [
      if (chapters.isNotEmpty) ...[
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          sliver: SliverToBoxAdapter(child: SectionTitle(s.favChaptersTitle)),
        ),
        _chapterList(repo, chapters),
      ],
      if (items.isNotEmpty) ...[
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          sliver: SliverToBoxAdapter(child: SectionTitle(s.favAzkarTitle)),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          sliver: SliverList.builder(
            itemCount: items.length,
            itemBuilder: (context, k) => _zikrTile(repo, items[k].$1, items[k].$2),
          ),
        ),
      ],
    ];
  }

  List<Widget> _results(AzkarRepository repo) {
    final s = S.of(context);
    final r = repo.search(_query);
    if (r.chapters.isEmpty && r.items.isEmpty) {
      return [
        SliverPadding(
          padding: const EdgeInsets.all(28),
          sliver: SliverToBoxAdapter(child: Text(s.noResults, textAlign: TextAlign.center)),
        ),
      ];
    }
    return [
      if (r.chapters.isNotEmpty) ...[
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          sliver: SliverToBoxAdapter(child: SectionTitle('${s.chaptersResults} (${s.n(r.chapters.length)})')),
        ),
        _chapterList(repo, r.chapters),
      ],
      if (r.items.isNotEmpty) ...[
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          sliver: SliverToBoxAdapter(child: SectionTitle('${s.azkarResults} (${s.n(r.items.length)})')),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          sliver: SliverList.builder(
            itemCount: r.items.length,
            itemBuilder: (context, k) => _zikrTile(repo, r.items[k].$1, r.items[k].$2),
          ),
        ),
      ],
    ];
  }
}

/// بطاقة قسم (بيضاء بأيقونة ذهبية كما في التصميم المرجعي) مع نسبة الإنجاز وزر إعادة الضبط.
class _SessionCard extends StatelessWidget {
  const _SessionCard({
    required this.session,
    required this.progress,
    required this.onOpen,
    required this.onReset,
  });

  final AzkarSession session;
  final double progress;
  final VoidCallback onOpen;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = S.of(context);
    final done = progress >= 1;
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onOpen,
      child: Ink(
        padding: const EdgeInsets.fromLTRB(14, 10, 8, 12),
        decoration: cardDecoration(context, highlighted: done),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.gold.withAlpha(35),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(session.icon, color: AppColors.gold),
                ),
                const Spacer(),
                if (progress > 0)
                  IconButton(
                    tooltip: s.resetCounter,
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.restart_alt_rounded, size: 20),
                    onPressed: onReset,
                  ),
              ],
            ),
            const Spacer(),
            Text(
              session.title(s),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 6),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  color: done ? theme.colorScheme.primary : AppColors.gold,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              done ? s.completedTodayShort : (progress > 0 ? s.percentDone(progress) : s.notStarted),
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _TasbihCard extends StatelessWidget {
  const _TasbihCard();

  @override
  Widget build(BuildContext context) {
    final tasbih = context.watch<TasbihController>();
    final theme = Theme.of(context);
    final s = S.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const TasbihScreen()),
      ),
      child: Ink(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        decoration: cardDecoration(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: AppColors.gold.withAlpha(35), shape: BoxShape.circle),
              child: const Icon(Icons.touch_app_rounded, color: AppColors.gold),
            ),
            const Spacer(),
            Text(
              s.digitalTasbih,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              tasbih.phrase,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textDirection: TextDirection.rtl,
              style: const TextStyle(fontFamily: AppFonts.reading, fontSize: 15),
            ),
            Text(
              s.currentCount(tasbih.count),
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
