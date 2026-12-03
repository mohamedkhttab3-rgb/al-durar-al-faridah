import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/services/notification_service.dart';
import 'core/services/storage.dart';
import 'features/azkar/data/azkar_repository.dart';
import 'features/hadith/data/hadith_repository.dart';
import 'features/home/shell_controller.dart';
import 'features/prayer/prayer_controller.dart';
import 'features/extras/extras_repository.dart';
import 'features/quran/data/quran_repository.dart';
import 'features/settings/settings_controller.dart';
import 'features/tasbih/tasbih_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Storage.init();
  await NotificationService.instance.init();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SettingsController()),
        ChangeNotifierProvider(create: (_) => ShellController()),
        // تُحمَّل البيانات في خيط منفصل (Isolate) حتى لا تتجمد الواجهة.
        ChangeNotifierProvider(create: (_) => QuranRepository()..load(), lazy: false),
        ChangeNotifierProvider(create: (_) => AzkarRepository()..load(), lazy: false),
        ChangeNotifierProvider(create: (_) => HadithRepository()..load(), lazy: false),
        ChangeNotifierProvider(create: (_) => TasbihController()),
        ChangeNotifierProvider(create: (_) => ExtrasRepository()),
        // مواقيت الصلاة؛ تُعاد جدولة الأذان للأيام القادمة عند كل فتح للتطبيق.
        ChangeNotifierProvider(create: (_) => PrayerController()..rescheduleAdhan(), lazy: false),
      ],
      child: const DurarApp(),
    ),
  );
}
