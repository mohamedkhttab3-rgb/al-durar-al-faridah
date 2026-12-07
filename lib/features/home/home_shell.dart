import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/strings.dart';

import '../../core/data/load_status.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/storage.dart';
import '../../core/services/system_settings.dart';
import '../../core/services/update_service.dart';
import '../../core/theme/app_theme.dart';
import '../azkar/data/azkar_repository.dart';
import '../azkar/screens/azkar_categories_screen.dart';
import '../azkar/screens/azkar_reader_screen.dart';
import '../prayer/location_picker_screen.dart';
import '../prayer/prayer_controller.dart';
import '../hadith/screens/hadith_list_screen.dart';
import '../quran/screens/surah_index_screen.dart';
import 'home_screen.dart';
import 'shell_controller.dart';

/// الهيكل الرئيسي: أربعة أقسام + شريط تنقل سفلي.
/// IndexedStack يحفظ حالة كل قسم (موضع التمرير، البحث...) عند التنقل.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final _notif = NotificationService.instance;

  @override
  void initState() {
    super.initState();
    _notif.tapPayload.addListener(_onTap);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _onTap(); // فُتح التطبيق بالضغط على إشعار
      await _enableAlertsOnce();
      await _batteryPromptOnce();
      await _checkUpdate();
    });
  }

  @override
  void dispose() {
    _notif.tapPayload.removeListener(_onTap);
    super.dispose();
  }

  /// أول تشغيل: تفعيل تنبيهات الأذان والإقامة والأذكار (يُطلب إذن الإشعارات مرة واحدة).
  Future<void> _enableAlertsOnce() async {
    final prayer = context.read<PrayerController>();
    final on = await prayer.enableAlertsOnce();
    if (!on || !mounted) return;
    final s = S.of(context);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(prayer.hasLocation ? s.alertsEnabledOnce : s.alertsNeedLocation),
      duration: const Duration(seconds: 6),
      action: prayer.hasLocation
          ? null
          : SnackBarAction(
              label: s.setLocation,
              onPressed: () => Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => const LocationPickerScreen())),
            ),
    ));
  }

  /// مرة واحدة: إن كان الأذان مفعّلاً والتطبيق مقيّد البطارية، نشرح ونطلب السماح.
  /// (شركات كثيرة توقف منبّهات التطبيقات المثبّتة من خارج المتجر لتوفير البطارية.)
  Future<void> _batteryPromptOnce() async {
    if (Storage.getBool(StorageKeys.batteryPromptDone, false) || !mounted) return;
    final prayer = context.read<PrayerController>();
    if (!prayer.adhanOn) return;
    final unrestricted = await SystemSettings.batteryUnrestricted();
    if (unrestricted != false || !mounted) return;
    await Storage.put(StorageKeys.batteryPromptDone, true);
    final s = S.of(context);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.notifications_active_rounded, color: AppColors.gold),
        title: Text(s.batteryPromptTitle),
        content: Text(s.batteryPromptBody, style: const TextStyle(height: 1.7)),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(s.later)),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              SystemSettings.openAutostart();
            },
            child: Text(s.healthAutostart.split(' (').first),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              SystemSettings.requestBatteryUnrestricted();
            },
            child: Text(s.healthAllow),
          ),
        ],
      ),
    );
  }

  /// إشعار داخل التطبيق إن صدر تحديث على الرابط نفسه.
  Future<void> _checkUpdate() async {
    final info = await UpdateService.check();
    if (info == null || !mounted) return;
    final s = S.of(context);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.system_update_rounded, color: AppColors.gold),
        title: Text(s.updateTitle),
        content: Text(s.updateBody, style: const TextStyle(height: 1.7)),
        actions: [
          TextButton(
            onPressed: () {
              UpdateService.dismiss(info.build);
              Navigator.of(ctx).pop();
            },
            child: Text(s.later),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.of(ctx).pop();
              SystemSettings.openUrl(info.apkUrl);
            },
            icon: const Icon(Icons.download_rounded),
            label: Text(s.updateNow),
          ),
        ],
      ),
    );
  }

  /// فتح الأذكار المناسبة عند الضغط على إشعار.
  void _onTap() {
    final payload = _notif.tapPayload.value;
    if (payload == null || !payload.startsWith('azkar:') || !mounted) return;
    final repo = context.read<AzkarRepository>();
    if (repo.status == LoadStatus.loading) {
      // ننتظر تحميل الأذكار ثم نعيد المحاولة
      void retry() {
        if (repo.status == LoadStatus.loading) return;
        repo.removeListener(retry);
        _onTap();
      }

      repo.addListener(retry);
      return;
    }
    _notif.tapPayload.value = null;
    final AzkarSession? session = switch (payload) {
      'azkar:morning' => repo.morning,
      'azkar:evening' => repo.evening,
      _ => (() {
          final c = repo.categories.where((c) => c.id == _afterPrayerChapter).firstOrNull;
          return c == null ? null : repo.sessionFor(c);
        })(),
    };
    if (session == null) return;
    Navigator.of(context).popUntil((r) => r.isFirst);
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => AzkarReaderScreen(session: session)));
  }

  /// باب «الأذكار بعد السلام من الصلاة» في حصن المسلم.
  static const _afterPrayerChapter = 25;

  @override
  Widget build(BuildContext context) {
    final shell = context.watch<ShellController>();
    final s = S.of(context);
    return PopScope(
      // زر الرجوع في أندرويد: من أي قسم ← الرئيسية، ومن الرئيسية ← الخروج.
      canPop: shell.tab == AppTab.home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) shell.go(AppTab.home);
      },
      child: Scaffold(
        body: IndexedStack(
          index: shell.tab.index,
          children: const [
            HomeScreen(),
            SurahIndexScreen(),
            AzkarCategoriesScreen(),
            HadithListScreen(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: shell.tab.index,
          onDestinationSelected: (i) => shell.go(AppTab.values[i]),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home_rounded),
              label: s.home,
            ),
            NavigationDestination(
              icon: const Icon(Icons.menu_book_outlined),
              selectedIcon: const Icon(Icons.menu_book_rounded),
              label: s.quran,
            ),
            NavigationDestination(
              icon: const Icon(Icons.wb_twilight_outlined),
              selectedIcon: const Icon(Icons.wb_twilight_rounded),
              label: s.azkar,
            ),
            NavigationDestination(
              icon: const Icon(Icons.format_quote_outlined),
              selectedIcon: const Icon(Icons.format_quote_rounded),
              label: s.hadith,
            ),
          ],
        ),
      ),
    );
  }
}
