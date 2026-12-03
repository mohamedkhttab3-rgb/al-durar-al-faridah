import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/data/load_status.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/hijri_date.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/widgets/ornaments.dart';
import '../azkar/data/azkar_repository.dart';
import '../azkar/screens/azkar_reader_screen.dart';
import '../hadith/data/hadith_repository.dart';
import '../hadith/screens/hadith_detail_screen.dart';
import '../prayer/prayer_controller.dart';
import '../prayer/prayer_screen.dart';
import '../qibla/qibla_screen.dart';
import '../extras/extras_screens.dart';
import '../quran/data/quran_repository.dart';
import '../quran/screens/surah_reader_screen.dart';
import '../settings/settings_screen.dart';
import '../tasbih/tasbih_screen.dart';
import 'shell_controller.dart';

/// الرئيسية: خلفية خضراء زمردية بزخرفة خفيفة، اسم التطبيق بالذهبي،
/// شبكة بطاقات بيضاء بأيقونات ذهبية، ثم بطاقات اليوم.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final background = dark ? AppColors.night : AppColors.emeraldDeep;
    final s = S.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light, // أيقونات شريط الحالة فاتحة على الخلفية الداكنة
      child: Scaffold(
        backgroundColor: background,
        body: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: IslamicPatternPainter(
                  color: AppColors.gold.withAlpha(dark ? 14 : 22),
                  cell: 64,
                ),
              ),
            ),
            SafeArea(
              bottom: false,
              // طبقة Material شفافة فوق الزخرفة: تُرسم عليها بطاقات Ink فلا تغطيها الزخرفة.
              child: Material(
                type: MaterialType.transparency,
                child: ReadableWidth(
                  maxWidth: 720,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                    children: [
                      const _Header(),
                      const SizedBox(height: 18),
                      const _SectionsGrid(),
                      _LightTitle(s.prayerTimes),
                      const _NextPrayerCard(),
                      _LightTitle(s.continueReading),
                      const _ContinueReadingCard(),
                      _LightTitle(s.todaysAzkar),
                      const _AzkarTodayCard(),
                      _LightTitle(s.hadithOfTheDay),
                      const _HadithOfDayCard(),
                    ],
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

void _push(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

// ───────────────────────── الترويسة ─────────────────────────

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final now = DateTime.now();
    final greeting = now.hour < 12 ? s.goodMorning : s.goodEvening;
    final date = MaterialLocalizations.of(context).formatFullDate(now);
    final adjust = context.select<PrayerController, int>((c) => c.hijriAdjust);
    final hijriDate = HijriDate.fromGregorian(now, adjustDays: adjust);

    return Column(
      children: [
        // الشريط العلوي: الإعدادات • الشعار الأفقي • اللغة والوضع الليلي
        SizedBox(
          height: 56,
          child: Row(
            children: [
              IconButton(
                tooltip: s.settings,
                color: Colors.white,
                icon: const Icon(Icons.settings_outlined),
                onPressed: () => _push(context, const SettingsScreen()),
              ),
              const Expanded(child: Center(child: HeaderLogo(onDark: true))),
              const LanguageToggleButton(color: Colors.white),
              const ThemeToggleButton(color: Colors.white),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Image.asset('assets/images/brand_art.png', width: 120, height: 120),
        const SizedBox(height: 10),
        Text(
          s.tagline,
          style: const TextStyle(color: AppColors.goldSoft, fontSize: 14, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(22),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: AppColors.gold.withAlpha(90)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // التاريخ الميلادي
              Text(
                '$greeting • $date',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.goldSoft, fontSize: 13),
              ),
              // التاريخ الهجري تحته (تقويم أم القرى)
              if (hijriDate != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    s.hijri(hijriDate),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.gold,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// ───────────────────────── شبكة الأقسام ─────────────────────────

class _SectionsGrid extends StatelessWidget {
  const _SectionsGrid();

  @override
  Widget build(BuildContext context) {
    final shell = context.read<ShellController>();
    final s = S.of(context);
    final tiles = <_Tile>[
      _Tile(Icons.menu_book_rounded, s.quran, () => shell.go(AppTab.quran)),
      _Tile(Icons.wb_twilight_rounded, s.azkar, () => shell.go(AppTab.azkar)),
      _Tile(Icons.format_quote_rounded, s.hadith, () => shell.go(AppTab.hadith)),
      _Tile(Icons.mosque_rounded, s.prayerTimes, () => _push(context, const PrayerScreen())),
      _Tile(Icons.explore_rounded, s.qiblaTitle, () => _push(context, const QiblaScreen())),
      _Tile(Icons.volunteer_activism_rounded, s.duasTitle, () => _push(context, const DuasScreen())),
      _Tile(Icons.auto_awesome_rounded, s.namesTitle, () => _push(context, const NamesOfAllahScreen())),
      _Tile(Icons.flight_takeoff_rounded, s.hajjTitle, () => _push(context, const HajjScreen())),
      _Tile(Icons.touch_app_rounded, s.tasbih, () => _push(context, const TasbihScreen())),
    ];
    // 9 أقسام: 3 أعمدة (تذكير الأذكار من شاشة الأذكار، و«عن التطبيق» من الإعدادات)
    final columns = MediaQuery.sizeOf(context).width >= 600 ? 5 : 3;

    return GridView.count(
      crossAxisCount: columns,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.05,
      children: [for (final t in tiles) _TileView(t)],
    );
  }
}

class _Tile {
  const _Tile(this.icon, this.label, this.onTap);
  final IconData icon;
  final String label;
  final VoidCallback onTap;
}

class _TileView extends StatelessWidget {
  const _TileView(this.tile);

  final _Tile tile;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: dark ? AppColors.nightCard : Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: tile.onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: AppColors.gold.withAlpha(30),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(tile.icon, color: AppColors.gold, size: 26),
            ),
            const SizedBox(height: 8),
            Text(
              tile.label,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: dark ? AppColors.nightInk : AppColors.emeraldDeep,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LightTitle extends StatelessWidget {
  const _LightTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 18,
            decoration: BoxDecoration(color: AppColors.gold, borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── الصلاة القادمة ─────────────────────────

class _NextPrayerCard extends StatefulWidget {
  const _NextPrayerCard();

  @override
  State<_NextPrayerCard> createState() => _NextPrayerCardState();
}

class _NextPrayerCardState extends State<_NextPrayerCard> {
  Timer? _tick;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.watch<PrayerController>();
    final next = c.hasLocation ? c.nextPrayer(_now) : null;
    if (next == null) {
      return _HomeTile(
        icon: Icons.mosque_rounded,
        title: s.prayerTimes,
        subtitle: s.setLocationPrompt,
        onTap: () => _push(context, const PrayerScreen()),
      );
    }
    final name = next.isSunrise ? s.sunrise : s.prayerName(next.kind!);
    final mins = next.time.difference(_now).inMinutes.clamp(0, 100000).toInt();
    final time = MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(next.time));
    return _HomeTile(
      icon: Icons.mosque_rounded,
      title: '${s.nextPrayerLabel}: $name',
      subtitle: '$time • ${s.nextIn(s.hoursMinutes(mins ~/ 60, mins % 60))} • ${c.place}',
      trailing: c.adhanOn
          ? const Icon(Icons.notifications_active_rounded, color: AppColors.gold)
          : const Icon(Icons.chevron_right_rounded),
      onTap: () => _push(context, const PrayerScreen()),
    );
  }
}

// ───────────────────────── متابعة القراءة ─────────────────────────

class _ContinueReadingCard extends StatelessWidget {
  const _ContinueReadingCard();

  @override
  Widget build(BuildContext context) {
    final quran = context.watch<QuranRepository>();
    final s = S.of(context);
    if (quran.status != LoadStatus.ready) {
      return _HomeTile(
        icon: Icons.menu_book_rounded,
        title: s.holyQuran,
        subtitle: quran.status == LoadStatus.loading ? s.loading : s.dataUnavailable,
        onTap: () => context.read<ShellController>().go(AppTab.quran),
      );
    }

    final pos = quran.lastRead;
    final surah = quran.surah(pos?.surah ?? 1)!;
    final ayah = (pos?.ayah ?? 1).clamp(1, surah.ayahCount).toInt();
    final page = quran.pageOfAyah(surah.number, ayah);

    return _HomeTile(
      icon: Icons.auto_stories_rounded,
      title: pos == null ? s.startReading : s.surahTitle(surah.displayName(s.isAr)),
      subtitle: pos == null ? s.fromFatiha : s.ayahPage(ayah, page),
      trailing: const Icon(Icons.play_circle_fill_rounded, size: 36, color: AppColors.gold),
      onTap: () => _push(
        context,
        SurahReaderScreen(surahNumber: surah.number, initialAyah: pos == null ? null : ayah),
      ),
    );
  }
}

// ───────────────────────── أذكار اليوم ─────────────────────────

class _AzkarTodayCard extends StatelessWidget {
  const _AzkarTodayCard();

  @override
  Widget build(BuildContext context) {
    final azkar = context.watch<AzkarRepository>();
    final s = S.of(context);
    final session = azkar.current;
    if (azkar.status != LoadStatus.ready || session == null) {
      return _HomeTile(
        icon: Icons.wb_twilight_rounded,
        title: s.azkar,
        subtitle: azkar.status == LoadStatus.loading ? s.loading : s.dataUnavailable,
        onTap: () => context.read<ShellController>().go(AppTab.azkar),
      );
    }

    final progress = azkar.completion(session);
    return _HomeTile(
      icon: session.icon,
      title: session.title(s),
      subtitle: progress >= 1
          ? s.completedToday
          : progress > 0
              ? s.doneContinue(progress)
              : s.fromHisn,
      bottom: Padding(
        padding: const EdgeInsets.only(top: 12),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(value: progress, minHeight: 6, color: AppColors.gold),
        ),
      ),
      onTap: () => _push(context, AzkarReaderScreen(session: session)),
    );
  }
}

// ───────────────────────── حديث اليوم ─────────────────────────

class _HadithOfDayCard extends StatelessWidget {
  const _HadithOfDayCard();

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<HadithRepository>();
    final s = S.of(context);
    final h = repo.hadithOfTheDay;
    if (h == null) {
      return _HomeTile(
        icon: Icons.format_quote_rounded,
        title: s.hadith,
        subtitle: repo.status == LoadStatus.loading ? s.loading : s.dataUnavailable,
        onTap: () => context.read<ShellController>().go(AppTab.hadith),
      );
    }
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => _push(context, HadithDetailScreen(hadith: h)),
      child: Ink(
        padding: const EdgeInsets.all(16),
        decoration: cardDecoration(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (s.isAr && h.narratorPhrase.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  h.narratorPhrase,
                  style: TextStyle(fontWeight: FontWeight.w700, color: theme.colorScheme.primary),
                ),
              ),
            Text(
              h.text,
              maxLines: s.isAr ? 5 : 3,
              overflow: TextOverflow.ellipsis,
              textDirection: TextDirection.rtl,
              style: const TextStyle(fontFamily: AppFonts.reading, fontSize: 18, height: 1.8),
            ),
            if (!s.isAr && h.textEn.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  h.textEn,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(fontSize: 14.5, height: 1.6),
                ),
              ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: Text(h.sourceLabel(s.isAr), style: theme.textTheme.bodySmall)),
                Text(
                  s.readHadith,
                  style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// بطاقة عامة بأيقونة وعنوان ووصف.
class _HomeTile extends StatelessWidget {
  const _HomeTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
    this.bottom,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailing;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Ink(
        padding: const EdgeInsets.all(16),
        decoration: cardDecoration(context),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.gold.withAlpha(30),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: AppColors.gold),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(subtitle, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
                trailing ?? const Icon(Icons.chevron_right_rounded),
              ],
            ),
            if (bottom != null) bottom!,
          ],
        ),
      ),
    );
  }
}
