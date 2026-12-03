import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/constants.dart';
import 'core/theme/app_theme.dart';
import 'features/settings/settings_controller.dart';
import 'features/splash/splash_screen.dart';

class DurarApp extends StatelessWidget {
  const DurarApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeMode = context.select<SettingsController, ThemeMode>((s) => s.themeMode);
    final locale = context.select<SettingsController, Locale>((s) => s.locale);
    return MaterialApp(
      title: locale.languageCode == 'ar' ? AppInfo.name : AppInfo.nameEn,
      debugShowCheckedModeBanner: false,
      // العربية: من اليمين لليسار — الإنجليزية: من اليسار لليمين (تلقائياً حسب اللغة).
      locale: locale,
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      home: const SplashScreen(),
    );
  }
}
