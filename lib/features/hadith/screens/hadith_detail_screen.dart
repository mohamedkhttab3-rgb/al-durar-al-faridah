import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/ornaments.dart';
import '../../settings/settings_controller.dart';
import '../data/hadith_models.dart';
import '../data/hadith_repository.dart';
import '../widgets/hadith_actions.dart';

/// تفاصيل الحديث: النص كاملاً بخط قابل للتكبير، وشريط أدوات من أربعة أزرار.
class HadithDetailScreen extends StatelessWidget {
  const HadithDetailScreen({super.key, required this.hadith});

  final Hadith hadith;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scale = context.select<SettingsController, double>((st) => st.fontScale);
    final favorite = context.select<HadithRepository, bool>((r) => r.isFavorite(hadith));
    final s = S.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(s.hadithNumber(hadith.id)),
        actions: const [FontSizeButton(), ThemeToggleButton()],
      ),
      body: ReadableWidth(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.gold.withAlpha(35),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  hadith.chapterLabel(s.isAr),
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: cardDecoration(context),
              child: SelectableText(
                hadith.text,
                textAlign: TextAlign.justify,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: AppFonts.reading,
                  fontSize: 22 * scale,
                  height: 2.0,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
            if (!s.isAr && hadith.textEn.isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: cardDecoration(context),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.translation,
                      style: TextStyle(fontWeight: FontWeight.w700, color: theme.colorScheme.primary),
                    ),
                    const SizedBox(height: 6),
                    if (hadith.narratorEn.isNotEmpty)
                      Text(
                        hadith.narratorEn,
                        style: TextStyle(fontSize: 15 * scale, fontStyle: FontStyle.italic, height: 1.6),
                      ),
                    SelectableText(
                      hadith.textEn,
                      textDirection: TextDirection.ltr,
                      style: TextStyle(fontSize: 16 * scale, height: 1.7, color: theme.colorScheme.onSurface),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withAlpha(16),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (s.isAr && hadith.narrator.isNotEmpty) _InfoRow(label: s.narrator, value: hadith.narrator),
                  _InfoRow(label: s.takhrij, value: hadith.sourceLabel(s.isAr)),
                  _InfoRow(label: s.reference, value: hadith.reference(s.isAr)),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: theme.brightness == Brightness.dark ? AppColors.nightCard : AppColors.emeraldDeep,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            children: [
              _ToolButton(
                icon: favorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                label: favorite ? s.inFavorites : s.favorite,
                onTap: () => context.read<HadithRepository>().toggleFavorite(hadith),
              ),
              _ToolButton(
                icon: Icons.copy_rounded,
                label: s.copy,
                onTap: () => HadithActions.copy(context, hadith),
              ),
              _ToolButton(
                icon: Icons.share_rounded,
                label: s.shareText,
                onTap: () => HadithActions.shareText(context, hadith),
              ),
              _ToolButton(
                icon: Icons.image_outlined,
                label: s.shareImage,
                onTap: () => HadithActions.shareImage(context, hadith),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$label: ',
              style: TextStyle(fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.primary),
            ),
            TextSpan(text: value),
          ],
        ),
        style: const TextStyle(height: 1.7),
      ),
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: AppColors.gold),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
