import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/widgets/ornaments.dart';
import 'tasbih_controller.dart';

/// السبحة الإلكترونية الحرة.
class TasbihScreen extends StatelessWidget {
  const TasbihScreen({super.key});

  Future<void> _addPhrase(BuildContext context) async {
    final s = S.of(context);
    final ctrl = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(s.addZikr),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          maxLength: 120,
          decoration: InputDecoration(hintText: s.typeZikr),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog), child: Text(s.cancel)),
          FilledButton(onPressed: () => Navigator.pop(dialog, ctrl.text), child: Text(s.add)),
        ],
      ),
    );
    ctrl.dispose();
    if (text != null && text.trim().isNotEmpty && context.mounted) {
      context.read<TasbihController>().addPhrase(text);
    }
  }

  Future<void> _removePhrase(BuildContext context, int index, String phrase) async {
    final s = S.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(s.deleteZikr),
        content: Text(s.deleteZikrConfirm(phrase)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false), child: Text(s.cancel)),
          FilledButton(onPressed: () => Navigator.pop(dialog, true), child: Text(s.delete)),
        ],
      ),
    );
    if (ok == true && context.mounted) context.read<TasbihController>().removePhrase(index);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<TasbihController>();
    final theme = Theme.of(context);
    final s = S.of(context);
    final cycle = t.target == 0 ? 0 : t.count % t.target;
    final progress = t.target == 0 ? 0.0 : cycle / t.target;
    final rounds = t.target == 0 ? 0 : t.count ~/ t.target;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.digitalTasbih),
        actions: [
          IconButton(
            tooltip: s.resetTasbih,
            icon: const Icon(Icons.restart_alt_rounded),
            onPressed: t.reset,
          ),
          const ThemeToggleButton(),
        ],
      ),
      body: ReadableWidth(
        maxWidth: 600,
        child: Column(
          children: [
            SizedBox(
              height: 56,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (var i = 0; i < t.phrases.length; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                      child: GestureDetector(
                        onLongPress: t.isCustom(i) ? () => _removePhrase(context, i, t.phrases[i]) : null,
                        child: ChoiceChip(
                          label: Text(
                            t.phrases[i],
                            textDirection: TextDirection.rtl,
                            style: const TextStyle(fontFamily: AppFonts.reading),
                          ),
                          selected: i == t.selected,
                          onSelected: (_) => t.select(i),
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                    child: ActionChip(
                      avatar: const Icon(Icons.add_rounded, size: 18),
                      label: Text(s.newZikr),
                      onPressed: () => _addPhrase(context),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: t.increment,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Text(
                        t.phrase,
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(fontFamily: AppFonts.reading, fontSize: 30, height: 1.7),
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: 230,
                      height: 230,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Positioned.fill(
                            child: CircularProgressIndicator(
                              value: t.target == 0 ? 1 : progress,
                              strokeWidth: 10,
                              color: AppColors.gold,
                              backgroundColor: theme.colorScheme.onSurface.withAlpha(20),
                            ),
                          ),
                          Container(
                            width: 190,
                            height: 190,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [AppColors.emeraldDeep, AppColors.emerald],
                                begin: Alignment.topRight,
                                end: Alignment.bottomLeft,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: FittedBox(
                                child: Text(
                                  s.n(t.count),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 64,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      t.target == 0 ? s.tapAnywhere : s.round(rounds + 1, cycle, t.target),
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Column(
                children: [
                  SegmentedButton<int>(
                    segments: [
                      for (final v in TasbihController.targets)
                        ButtonSegment<int>(
                          value: v,
                          label: Text(v == 0 ? s.noLimit : s.n(v)),
                        ),
                    ],
                    selected: {t.target},
                    showSelectedIcon: false,
                    onSelectionChanged: (s) => t.setTarget(s.first),
                  ),
                  const SizedBox(height: 8),
                  Text(s.total(t.total), style: theme.textTheme.bodySmall),
                  if (t.phrases.length > TasbihController.defaults.length)
                    Text(s.longPressToDelete, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
