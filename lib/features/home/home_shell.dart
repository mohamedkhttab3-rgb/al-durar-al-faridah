import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/strings.dart';

import '../azkar/screens/azkar_categories_screen.dart';
import '../hadith/screens/hadith_list_screen.dart';
import '../quran/screens/surah_index_screen.dart';
import 'home_screen.dart';
import 'shell_controller.dart';

/// الهيكل الرئيسي: أربعة أقسام + شريط تنقل سفلي.
/// IndexedStack يحفظ حالة كل قسم (موضع التمرير، البحث...) عند التنقل.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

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
