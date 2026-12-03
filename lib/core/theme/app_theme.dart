import 'package:flutter/material.dart';

/// ألوان الهوية: أخضر زمردي + بيج دافئ + ذهبي.
class AppColors {
  AppColors._();

  static const emerald = Color(0xFF0F5C4D);
  static const emeraldDeep = Color(0xFF0A3F35);
  static const emeraldLight = Color(0xFF5FC2A8);
  static const gold = Color(0xFFC9A24B);
  static const goldSoft = Color(0xFFE7D3A1);

  static const beige = Color(0xFFF7F1E3);
  static const paper = Color(0xFFFFFBF2);
  static const ink = Color(0xFF1F2A27);

  /// ورقة المصحف (نهاري) والخلفية الليلية لشاشة القراءة.
  static const mushafPaper = Color(0xFFFAF6EE);
  static const mushafNight = Color(0xFF121212);
  static const mushafInkNight = Color(0xFFE6E1D6);

  static const night = Color(0xFF0D1714);
  static const nightCard = Color(0xFF16231F);
  static const nightInk = Color(0xFFE9E3D3);
}

/// الخطوط المضمّنة في التطبيق (انظر pubspec.yaml).
class AppFonts {
  AppFonts._();

  /// خط الواجهة والقوائم.
  static const ui = 'Cairo';

  /// خط نصوص الأذكار والأحاديث (يُظهر التشكيل بوضوح).
  static const reading = 'Amiri';

  /// خط مصحف المدينة الرقمي — مطابق لنص مجمع الملك فهد.
  static const quran = 'UthmanicHafs';
}

class AppTheme {
  AppTheme._();

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final background = isDark ? AppColors.night : AppColors.beige;
    final card = isDark ? AppColors.nightCard : AppColors.paper;
    final ink = isDark ? AppColors.nightInk : AppColors.ink;

    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.emerald,
      brightness: brightness,
      primary: isDark ? AppColors.emeraldLight : AppColors.emerald,
      onPrimary: isDark ? AppColors.night : Colors.white,
      secondary: AppColors.gold,
      surface: card,
      onSurface: ink,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: AppFonts.ui,
      scaffoldBackgroundColor: background,
      dividerColor: ink.withAlpha(25),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: AppFonts.ui,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: ink,
        ),
      ),
      // شريط تنقل أخضر داكن بأيقونات ذهبية (مستوحى من التصميم المرجعي).
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark ? const Color(0xFF0A2620) : AppColors.emeraldDeep,
        indicatorColor: AppColors.gold.withAlpha(45),
        elevation: 0,
        height: 68,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? AppColors.gold
                : Colors.white.withAlpha(170),
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: AppFonts.ui,
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? AppColors.gold
                : Colors.white.withAlpha(170),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: ink.withAlpha(20)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: ink.withAlpha(20)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 1.4),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }
}

/// زخرفة البطاقات الموحدة في التطبيق.
BoxDecoration cardDecoration(BuildContext context, {bool highlighted = false}) {
  final theme = Theme.of(context);
  return BoxDecoration(
    color: theme.colorScheme.surface,
    borderRadius: BorderRadius.circular(18),
    border: Border.all(
      color: highlighted ? AppColors.gold : theme.colorScheme.onSurface.withAlpha(18),
      width: highlighted ? 1.6 : 1,
    ),
    boxShadow: theme.brightness == Brightness.light
        ? [BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 10, offset: const Offset(0, 3))]
        : null,
  );
}
