import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/data/load_status.dart';
import '../../../core/l10n/strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/arabic_text.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/ornaments.dart';
import '../../tasbih/tasbih_controller.dart';
import '../../tasbih/tasbih_screen.dart';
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
    final q = ArabicText.normalize(_query).toLowerCase();
    final all = q.isEmpty
        ? repo.categories
        : repo.categories
            .where((c) => ArabicText.normalize(c.title).contains(q) || c.titleEn.toLowerCase().contains(q))
            .toList();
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
          padding: const EdgeInsets.symmetric(horizontal: 12),
          sliver: SliverToBoxAdapter(child: SectionTitle(s.allHisnChapters)),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          sliver: SliverToBoxAdapter(
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: s.searchChaptersHint,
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
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
          sliver: SliverList.builder(
            itemCount: all.length,
            itemBuilder: (context, i) {
              final c = all[i];
              final session = repo.sessionFor(c);
              final p = repo.completion(session);
              return ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                leading: const Icon(Icons.menu_book_rounded, color: AppColors.gold),
                title: Text(c.displayTitle(s.isAr)),
                subtitle: Text(s.adhkarCount(c.items.length)),
                trailing: p > 0
                    ? Text(
                        s.pct(p),
                        style: TextStyle(color: Theme.of(context).colorScheme.primary),
                      )
                    : const Icon(Icons.chevron_right_rounded),
                onTap: () => _openSession(session),
              );
            },
          ),
        ),
      ],
    );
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
