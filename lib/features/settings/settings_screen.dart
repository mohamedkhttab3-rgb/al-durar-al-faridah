import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/widgets/ornaments.dart';
import '../about/about_screen.dart';
import '../azkar/screens/reminder_settings_screen.dart';
import '../quran/utils/jalalah_highlighter.dart';
import 'settings_controller.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final st = context.watch<SettingsController>();
    final s = S.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: Text(s.settings)),
      body: ReadableWidth(
        maxWidth: 640,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            SectionTitle(s.language),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'ar', label: Text('العربية')),
                ButtonSegment(value: 'en', label: Text('English')),
              ],
              selected: {st.languageCode},
              onSelectionChanged: (v) => st.setLanguage(v.first),
            ),
            SectionTitle(s.appearance),
            SegmentedButton<ThemeMode>(
              segments: [
                ButtonSegment(value: ThemeMode.light, label: Text(s.light), icon: const Icon(Icons.light_mode_outlined)),
                ButtonSegment(value: ThemeMode.dark, label: Text(s.dark), icon: const Icon(Icons.dark_mode_outlined)),
                ButtonSegment(
                  value: ThemeMode.system,
                  label: Text(s.system),
                  icon: const Icon(Icons.brightness_auto_outlined),
                ),
              ],
              selected: {st.themeMode},
              onSelectionChanged: (v) => st.setThemeMode(v.first),
            ),
            SectionTitle(s.reading),
            Container(
              decoration: cardDecoration(context),
              child: Column(
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: FontSizePanel(),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: Icon(
                      Icons.format_color_text_rounded,
                      color: dark ? JalalahHighlighter.darkColor : JalalahHighlighter.lightColor,
                    ),
                    title: Text(s.jalalahTitle),
                    subtitle: Text(s.jalalahSubtitle),
                    value: st.highlightJalalah,
                    onChanged: st.setHighlightJalalah,
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: const Icon(Icons.lightbulb_outline, color: AppColors.gold),
                    title: Text(s.keepScreenOn),
                    subtitle: Text(s.keepScreenOnSubtitle),
                    value: st.keepScreenOn,
                    onChanged: st.setKeepScreenOn,
                  ),
                ],
              ),
            ),
            if (!kIsWeb) SectionTitle(s.notifications),
            if (!kIsWeb) Container(
              decoration: cardDecoration(context),
              child: ListTile(
                leading: const Icon(Icons.notifications_active_outlined, color: AppColors.gold),
                title: Text(s.morningEveningReminders),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const ReminderSettingsScreen()),
                ),
              ),
            ),
            SectionTitle(s.about),
            Container(
              decoration: cardDecoration(context),
              child: ListTile(
                leading: const Icon(Icons.info_outline_rounded, color: AppColors.gold),
                title: Text(s.aboutApp),
                subtitle: Text(s.sourcesAndPrivacy),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const AboutScreen()),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
