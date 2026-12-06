import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// النسخ والمشاركة (نصاً أو صورة).
class ShareService {
  ShareService._();

  static Future<void> copy(String text) => Clipboard.setData(ClipboardData(text: text));

  static Future<void> shareText(BuildContext context, String text) {
    return Share.share(text, sharePositionOrigin: _origin(context));
  }

  /// يلتقط الودجت المحاط بـ RepaintBoundary ذي المفتاح [boundaryKey] كصورة PNG ويشاركها.
  static Future<void> shareBoundaryAsImage(
    BuildContext context,
    GlobalKey boundaryKey, {
    String? caption,
  }) async {
    final origin = _origin(context);
    final boundary = boundaryKey.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary) return;

    final ui.Image image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (data == null) return;

    if (kIsWeb) {
      // المتصفح: لا نظام ملفات؛ تُشارك الصورة من الذاكرة (أو تُنزَّل إن لم تدعم المشاركة)
      await Share.shareXFiles(
        [XFile.fromData(data.buffer.asUint8List(), mimeType: 'image/png', name: 'aya.png')],
        text: caption,
      );
      return;
    }

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/zad_${DateTime.now().millisecondsSinceEpoch}.png');
    await file.writeAsBytes(data.buffer.asUint8List(), flush: true);

    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'image/png')],
      text: caption,
      sharePositionOrigin: origin,
    );
  }

  /// مطلوب على iPad لتحديد موضع نافذة المشاركة.
  static Rect? _origin(BuildContext context) {
    final box = context.findRenderObject();
    if (box is RenderBox && box.hasSize) {
      return box.localToGlobal(Offset.zero) & box.size;
    }
    return null;
  }
}
