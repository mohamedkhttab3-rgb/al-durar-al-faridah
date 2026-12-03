import 'package:flutter/material.dart';

import '../../../core/l10n/strings.dart';
import '../../../core/services/share_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/share_image_screen.dart';
import '../data/hadith_models.dart';

/// أفعال مشتركة على الحديث (نسخ ومشاركة نصاً وصورة).
class HadithActions {
  HadithActions._();

  /// الحد الأقصى لطول الحديث في البطاقة المصوّرة حتى تبقى مقروءة.
  static const maxImageLength = 1500;

  static String _text(BuildContext context, Hadith h) {
    final s = S.of(context);
    return h.toShareText(isAr: s.isAr, appName: s.appName);
  }

  static Future<void> copy(BuildContext context, Hadith h) async {
    final s = S.of(context);
    await ShareService.copy(_text(context, h));
    if (context.mounted) showSnack(context, s.hadithCopied);
  }

  static Future<void> shareText(BuildContext context, Hadith h) =>
      ShareService.shareText(context, _text(context, h));

  static Future<void> shareImage(BuildContext context, Hadith h) async {
    final s = S.of(context);
    if (h.text.length > maxImageLength) {
      showSnack(context, s.hadithTooLong);
      return;
    }
    await openShareImage(
      context,
      text: h.text,
      textFont: AppFonts.reading,
      header: s.hadithHeader,
      footer: '${h.sourceLabel(s.isAr)} • ${h.reference(s.isAr)}',
      caption: _text(context, h),
    );
  }
}
