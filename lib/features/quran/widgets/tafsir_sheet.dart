import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/strings.dart';
import '../../../core/services/share_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../settings/settings_controller.dart';
import '../data/quran_repository.dart';
import '../utils/jalalah_highlighter.dart';

/// نافذة سفلية: نص الآية بالتشكيل، وتحته التفسير الميسر، مع النسخ والتنقل بين الآيات.
Future<void> showTafsirSheet(BuildContext context, {required int surah, required int ayah}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _TafsirSheet(surah: surah, ayah: ayah),
  );
}

class _TafsirSheet extends StatefulWidget {
  const _TafsirSheet({required this.surah, required this.ayah});

  final int surah;
  final int ayah;

  @override
  State<_TafsirSheet> createState() => _TafsirSheetState();
}

class _TafsirSheetState extends State<_TafsirSheet> {
  late int _ayah = widget.ayah;
  late final Future<List<List<String>>> _load = context.read<QuranRepository>().loadTafsir();

  String _copyText(S s, QuranRepository repo, String ayahText, String tafsir) {
    final surah = repo.surah(widget.surah);
    final name = surah?.displayName(s.isAr) ?? '';
    return '$ayahText\n[${s.surahTitle(name)} : ${s.n(_ayah)}]\n\n'
        '${s.tafsirTitle}:\n$tafsir\n\n— ${s.appName}';
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final repo = context.read<QuranRepository>();
    final settings = context.watch<SettingsController>();
    final theme = Theme.of(context);
    final surah = repo.surah(widget.surah);
    final ayah = repo.ayah(widget.surah, _ayah);
    if (surah == null || ayah == null) return const SizedBox(height: 120);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.62,
      minChildSize: 0.35,
      maxChildSize: 0.95,
      builder: (context, scroll) => FutureBuilder<List<List<String>>>(
        future: _load,
        builder: (context, snap) {
          final tafsir = repo.tafsirOf(widget.surah, _ayah);
          final range = repo.tafsirRange(widget.surah, _ayah);
          return ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: s.previousAyah,
                    onPressed: _ayah > 1 ? () => setState(() => _ayah--) : null,
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                  Expanded(
                    child: Text(
                      '${s.surahTitle(surah.displayName(s.isAr))} • ${s.ayahLabel(_ayah)}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                    ),
                  ),
                  IconButton(
                    tooltip: s.nextAyah,
                    onPressed: _ayah < surah.ayahCount ? () => setState(() => _ayah++) : null,
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                decoration: BoxDecoration(
                  color: theme.brightness == Brightness.dark ? AppColors.mushafNight : AppColors.mushafPaper,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.gold.withAlpha(120)),
                ),
                child: Text.rich(
                  JalalahHighlighter.build(
                    ayah.text,
                    style: TextStyle(
                      fontFamily: AppFonts.quran,
                      fontSize: 24,
                      height: 2.0,
                      color: theme.brightness == Brightness.dark ? AppColors.mushafInkNight : Colors.black,
                    ),
                    brightness: theme.brightness,
                    enabled: settings.highlightJalalah,
                  ),
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(Icons.menu_book_rounded, color: AppColors.gold, size: 20),
                  const SizedBox(width: 6),
                  Text(s.tafsirTitle, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  if (range.$1 != range.$2) ...[
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        s.sharedTafsir(range.$1, range.$2),
                        style: theme.textTheme.bodySmall?.copyWith(color: AppColors.gold),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              if (snap.connectionState != ConnectionState.done)
                const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
              else if (tafsir == null)
                Text(s.tafsirUnavailable)
              else
                SelectableText(
                  tafsir,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.justify,
                  style: TextStyle(
                    fontFamily: AppFonts.reading,
                    fontSize: 19 * settings.fontScale,
                    height: 1.9,
                  ),
                ),
              const SizedBox(height: 18),
              if (tafsir != null)
                FilledButton.icon(
                  onPressed: () async {
                    await ShareService.copy(_copyText(s, repo, ayah.text, tafsir));
                    if (context.mounted) showSnack(context, s.ayahTafsirCopied);
                  },
                  icon: const Icon(Icons.copy_rounded),
                  label: Text(s.copyAyahWithTafsir),
                ),
              const SizedBox(height: 10),
              Text(s.tafsirSource, style: theme.textTheme.bodySmall, textAlign: TextAlign.center),
            ],
          );
        },
      ),
    );
  }
}
