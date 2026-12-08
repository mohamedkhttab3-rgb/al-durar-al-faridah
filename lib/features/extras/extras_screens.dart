import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/data/load_status.dart';
import '../../core/l10n/strings.dart';
import '../../core/services/share_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/widgets/share_image_screen.dart';
import '../azkar/data/azkar_repository.dart';
import '../azkar/screens/azkar_reader_screen.dart';
import '../quran/data/quran_repository.dart';
import '../quran/utils/jalalah_highlighter.dart';
import '../settings/settings_controller.dart';
import 'extras_repository.dart';

/// غلاف يحمّل extras.json ثم يبني المحتوى.
class _ExtrasLoader extends StatelessWidget {
  const _ExtrasLoader({required this.title, required this.builder});

  final String title;
  final Widget Function(BuildContext, ExtrasData) builder;

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<ExtrasRepository>();
    repo.ensureLoaded();
    final s = S.of(context);
    final data = repo.data;
    return Scaffold(
      appBar: AppBar(title: Text(title), actions: const [ThemeToggleButton()]),
      body: switch (repo.status) {
        LoadStatus.loading => const LoadingView(),
        LoadStatus.ready when data != null => builder(context, data),
        _ => EmptyDataView(title: s.dataUnavailable, message: s.dataUnavailable),
      },
    );
  }
}

/// بطاقة مقطع قرآني بنصه وخط المصحف، مع اسم السورة ورقم الآيات ونسخ.
class QuranPassageCard extends StatelessWidget {
  const QuranPassageCard({super.key, required this.passage});

  final QuranPassage passage;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final settings = context.watch<SettingsController>();
    final surah = context.read<QuranRepository>().surah(passage.surah);
    final name = surah?.displayName(s.isAr) ?? '';
    final ref = passage.from == passage.to
        ? '${s.surahTitle(name)} : ${s.n(passage.from)}'
        : '${s.surahTitle(name)} : ${s.n(passage.from)}–${s.n(passage.to)}';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 8, 6, 12),
      decoration: cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.menu_book_rounded, color: AppColors.gold, size: 18),
              const SizedBox(width: 6),
              Expanded(child: Text(ref, style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700))),
              IconButton(
                tooltip: s.copy,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.copy_rounded, size: 19),
                onPressed: () async {
                  await ShareService.copy('${passage.text}\n[$ref]\n\n— ${s.appName}');
                  if (context.mounted) showSnack(context, s.copied);
                },
              ),
              IconButton(
                tooltip: s.shareAsImage,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.image_outlined, size: 20),
                onPressed: () => openShareImage(
                  context,
                  text: passage.text,
                  textFont: AppFonts.quran,
                  header: ref,
                  footer: s.appName,
                  caption: '${passage.text}\n[$ref]',
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: Text.rich(
              JalalahHighlighter.build(
                passage.text,
                style: TextStyle(
                  fontFamily: AppFonts.quran,
                  fontSize: 22 * settings.fontScale,
                  height: 2.0,
                  color: theme.colorScheme.onSurface,
                ),
                brightness: theme.brightness,
                enabled: settings.highlightJalalah,
              ),
              textAlign: TextAlign.justify,
              textDirection: TextDirection.rtl,
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── الأدعية ─────────────────────────

class DuasScreen extends StatelessWidget {
  const DuasScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return DefaultTabController(
      length: 2,
      child: _ExtrasLoader(
        title: s.duasTitle,
        builder: (context, data) {
          final azkar = context.watch<AzkarRepository>();
          return Column(
            children: [
              TabBar(tabs: [Tab(text: s.quranicDuas), Tab(text: s.propheticDuas)]),
              Expanded(
                child: TabBarView(
                  children: [
                    ListView.builder(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 28),
                      itemCount: data.quranDuas.length,
                      itemBuilder: (context, i) => QuranPassageCard(passage: data.quranDuas[i]),
                    ),
                    ListView(
                      padding: const EdgeInsets.fromLTRB(10, 8, 10, 28),
                      children: [
                        for (final id in data.propheticChapters)
                          if (azkar.byId(id) case final c?)
                            ListTile(
                              leading: NumberBadge(s.n(c.id)),
                              title: Text(c.displayTitle(s.isAr)),
                              subtitle: Text(s.adhkarCount(c.items.length)),
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                                builder: (_) => AzkarReaderScreen(session: azkar.sessionFor(c)),
                              )),
                            ),
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(s.propheticDuasNote, style: Theme.of(context).textTheme.bodySmall),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ───────────────────────── أسماء الله الحسنى ─────────────────────────

class NamesOfAllahScreen extends StatelessWidget {
  const NamesOfAllahScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return _ExtrasLoader(
      title: s.namesTitle,
      builder: (context, data) {
        final theme = Theme.of(context);
        final width = MediaQuery.sizeOf(context).width;
        final columns = width >= 900 ? 5 : (width >= 600 ? 4 : 3);
        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              sliver: SliverToBoxAdapter(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.gold.withAlpha(28),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(data.namesNote, style: const TextStyle(fontSize: 13.5, height: 1.7)),
                ),
              ),
            ),
            if (data.namesMeanings.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    children: [
                      const Icon(Icons.touch_app_rounded, size: 18, color: AppColors.gold),
                      const SizedBox(width: 6),
                      Expanded(child: Text(s.namesTapHint, style: theme.textTheme.bodySmall)),
                    ],
                  ),
                ),
              ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
              sliver: SliverGrid.builder(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.15,
                ),
                itemCount: data.names.length,
                itemBuilder: (context, i) {
                  final meaning = i < data.namesMeanings.length ? data.namesMeanings[i] : '';
                  final card = Container(
                    decoration: cardDecoration(context),
                    padding: const EdgeInsets.all(6),
                    child: Stack(
                      children: [
                        PositionedDirectional(
                          top: 0,
                          start: 2,
                          child: Text(s.n(i + 1), style: theme.textTheme.bodySmall?.copyWith(color: AppColors.gold)),
                        ),
                        Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              data.names[i],
                              textDirection: TextDirection.rtl,
                              style: TextStyle(
                                fontFamily: AppFonts.reading,
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: theme.brightness == Brightness.dark ? AppColors.goldSoft : AppColors.emeraldDeep,
                              ),
                            ),
                          ),
                        ),
                        if (meaning.isNotEmpty)
                          PositionedDirectional(
                            bottom: 0,
                            end: 2,
                            child: Icon(Icons.info_outline_rounded, size: 14, color: AppColors.gold.withAlpha(170)),
                          ),
                      ],
                    ),
                  );
                  if (meaning.isEmpty) return card;
                  // الوقوف بالمؤشر (الكمبيوتر) أو الضغط المطوّل: لمحة سريعة — الضغط: المعنى كاملاً
                  return Tooltip(
                    message: meaning,
                    waitDuration: const Duration(milliseconds: 350),
                    showDuration: const Duration(seconds: 6),
                    textAlign: TextAlign.right,
                    textStyle: const TextStyle(fontSize: 13.5, height: 1.6, color: Colors.white),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => _showNameMeaning(context, data, i),
                        child: card,
                      ),
                    ),
                  );
                },
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
              sliver: SliverToBoxAdapter(
                child: Text(
                  '${s.sourceLabel}: ${data.namesSource}'
                  '${data.namesMeaningsSource.isEmpty ? '' : '\n${s.namesMeaningsLabel}: ${data.namesMeaningsSource}'}',
                  style: theme.textTheme.bodySmall?.copyWith(height: 1.6),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// بطاقة معنى الاسم، مع التنقل للاسم السابق/التالي.
Future<void> _showNameMeaning(BuildContext context, ExtrasData data, int start) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) {
      var i = start;
      return StatefulBuilder(
        builder: (ctx, setState) {
          final s = S.of(ctx);
          final theme = Theme.of(ctx);
          final n = data.names.length;
          return SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.75),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(s.n(i + 1), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.gold)),
                    const SizedBox(height: 14),
                    Text(
                      data.names[i],
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontFamily: AppFonts.reading,
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                        color: theme.brightness == Brightness.dark ? AppColors.goldSoft : AppColors.emeraldDeep,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      data.namesMeanings[i],
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(fontSize: 16.5, height: 1.9),
                    ),
                    const SizedBox(height: 10),
                    Text(s.namesMeaningsShortSource, style: theme.textTheme.bodySmall),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: i > 0 ? () => setState(() => i--) : null,
                            icon: const Icon(Icons.arrow_back_rounded), // يُعكس تلقائياً في العربية
                            label: Text(s.previous),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: i < n - 1 ? () => setState(() => i++) : null,
                            icon: const Icon(Icons.arrow_forward_rounded),
                            label: Text(s.next),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

// ───────────────────────── مناسك الحج والعمرة ─────────────────────────

class HajjScreen extends StatelessWidget {
  const HajjScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return DefaultTabController(
      length: 2,
      child: _ExtrasLoader(
        title: s.hajjTitle,
        builder: (context, data) => Column(
          children: [
            TabBar(tabs: [for (final sec in data.hajj) Tab(text: sec.title)]),
            Expanded(
              child: TabBarView(
                children: [
                  for (final sec in data.hajj)
                    ListView(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 28),
                      children: [
                        Text(data.hajjIntro, style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.7)),
                        const SizedBox(height: 10),
                        for (var i = 0; i < sec.steps.length; i++) _HajjStepCard(index: i + 1, step: sec.steps[i]),
                        const SizedBox(height: 8),
                        Text(s.referencesLabel, style: const TextStyle(fontWeight: FontWeight.w800)),
                        for (final r in data.hajjReferences)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text('• $r', style: Theme.of(context).textTheme.bodySmall),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HajjStepCard extends StatelessWidget {
  const _HajjStepCard({required this.index, required this.step});

  final int index;
  final HajjStep step;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final azkar = context.watch<AzkarRepository>();
    final theme = Theme.of(context);
    final settings = context.watch<SettingsController>();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: cardDecoration(context),
      child: Theme(
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: index == 1,
          leading: NumberBadge(s.n(index), size: 34),
          title: Text(step.title, style: const TextStyle(fontWeight: FontWeight.w800)),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(step.text, style: TextStyle(fontSize: 15.5 * settings.fontScale, height: 1.85)),
            for (final a in step.ayat) ...[
              const SizedBox(height: 10),
              QuranPassageCard(passage: a),
            ],
            for (final id in step.chapters)
              if (azkar.byId(id) case final c?) ...[
                const SizedBox(height: 8),
                Text(c.title, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.gold)),
                for (final z in c.items)
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.gold.withAlpha(24),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          z.text,
                          textDirection: TextDirection.rtl,
                          style: TextStyle(fontFamily: AppFonts.reading, fontSize: 19 * settings.fontScale, height: 1.9),
                        ),
                        if (z.reference.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(z.reference, style: theme.textTheme.bodySmall),
                          ),
                      ],
                    ),
                  ),
              ],
          ],
        ),
      ),
    );
  }
}
