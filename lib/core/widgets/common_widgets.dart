import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../features/settings/settings_controller.dart';
import '../l10n/strings.dart';
import '../theme/app_theme.dart';

/// زر التبديل بين الوضع النهاري والليلي — يظهر في شريط كل قسم.
class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({super.key, this.color});

  /// لون الأيقونة (اختياري — للخلفيات الداكنة مثل الرئيسية).
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final s = S.of(context);
    return IconButton(
      color: color,
      tooltip: isDark ? s.lightMode : s.darkMode,
      icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
      onPressed: () => context.read<SettingsController>().toggleTheme(Theme.of(context).brightness),
    );
  }
}

/// زر التبديل بين العربية والإنجليزية.
class LanguageToggleButton extends StatelessWidget {
  const LanguageToggleButton({super.key, this.color});

  final Color? color;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return IconButton(
      color: color,
      tooltip: s.switchLanguage,
      icon: const Icon(Icons.translate_rounded),
      onPressed: () => context.read<SettingsController>().toggleLanguage(),
    );
  }
}

/// شعار التطبيق الأفقي للشريط العلوي (ارتفاع 38).
/// [onDark]: على خلفية داكنة ⇒ النسخة الذهبية، وإلا النسخة الخضراء.
/// في الواجهة الإنجليزية: الأيقونة + الاسم بالإنجليزية.
class HeaderLogo extends StatelessWidget {
  const HeaderLogo({super.key, required this.onDark, this.height = 38});

  final bool onDark;
  final double height;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    if (s.isAr) {
      return Image.asset(
        onDark ? 'assets/images/header_logo_dark.png' : 'assets/images/header_logo.png',
        height: height,
        semanticLabel: s.appName,
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(height * 0.22),
          child: Image.asset('assets/images/app_icon_small.png', width: height, height: height),
        ),
        const SizedBox(width: 8),
        Text(
          s.appName,
          style: TextStyle(
            fontFamily: AppFonts.reading,
            fontWeight: FontWeight.w700,
            fontSize: height * 0.52,
            color: onDark ? AppColors.gold : AppColors.emeraldDeep,
          ),
        ),
      ],
    );
  }
}

/// زر تغيير حجم خط القراءة (يفتح لوحة بمنزلق ومعاينة).
class FontSizeButton extends StatelessWidget {
  const FontSizeButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: S.of(context).fontSize,
      icon: const Icon(Icons.format_size),
      onPressed: () => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (_) => const FontSizePanel(),
      ),
    );
  }
}

class FontSizePanel extends StatelessWidget {
  const FontSizePanel({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(S.of(context).readingFontSize, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Row(
              children: [
                IconButton.filledTonal(
                  onPressed: settings.decreaseFont,
                  icon: const Icon(Icons.remove),
                ),
                Expanded(
                  child: Slider(
                    value: settings.fontScale,
                    min: SettingsController.minScale,
                    max: SettingsController.maxScale,
                    divisions: 12,
                    label: S.of(context).pct(settings.fontScale),
                    onChanged: settings.setFontScale,
                  ),
                ),
                IconButton.filledTonal(
                  onPressed: settings.increaseFont,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            Text(
              'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
              textDirection: TextDirection.rtl,
              style: TextStyle(fontFamily: AppFonts.reading, fontSize: 22 * settings.fontScale),
            ),
          ],
        ),
      ),
    );
  }
}

/// رسالة عند عدم توفر البيانات أو فشل تحميلها.
class EmptyDataView extends StatelessWidget {
  const EmptyDataView({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.inventory_2_outlined,
    this.error,
  });

  final String title;
  final String message;
  final IconData icon;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: theme.colorScheme.primary.withAlpha(150)),
            const SizedBox(height: 16),
            Text(title, style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
            if (error != null) ...[
              const SizedBox(height: 12),
              SelectableText(
                error!,
                textDirection: TextDirection.ltr,
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.label});

  final String? label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 12),
          Text(label ?? S.of(context).loading),
        ],
      ),
    );
  }
}

/// عنوان قسم صغير داخل الصفحات.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 18,
            decoration: BoxDecoration(
              color: AppColors.gold,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// زخرفة رقم داخل دائرة (رقم السورة، العداد...).
class NumberBadge extends StatelessWidget {
  const NumberBadge(this.text, {super.key, this.size = 40});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: primary.withAlpha(22),
        border: Border.all(color: AppColors.gold.withAlpha(160), width: 1.2),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: size * 0.34, fontWeight: FontWeight.w700, color: primary),
      ),
    );
  }
}

void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message), duration: const Duration(seconds: 2)));
}
