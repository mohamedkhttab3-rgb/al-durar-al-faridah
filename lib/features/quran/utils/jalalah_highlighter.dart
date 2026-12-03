import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// «مصحف الجلالة»: تلوين لفظ الجلالة وكل صيغه المتصلة داخل نص الآية.
///
/// الفكرة: نقسّم الآية إلى كلمات (مع الإبقاء على الفواصل كما هي)، ونحسب لكل كلمة
/// «هيكلها» بعد حذف التشكيل والعلامات العثمانية وتوحيد الألفات، ثم نطابق الهيكل
/// كاملاً (من أول الكلمة لآخرها) مع النمط. المطابقة الكاملة للكلمة هي ما يمنع
/// تلوين كلمات مشابهة مثل: اللاتي، اللائي، اللات، اللهو، اللهب، للهدى، ظلله.
///
/// تُلوَّن الكلمة كاملة في TextSpan واحد، فلا تنقطع حروفها ولا يتشوّه التشكيل.
class JalalahHighlighter {
  JalalahHighlighter._();

  static const Color lightColor = Color(0xFFB71C1C);
  static const Color darkColor = Color(0xFFEF5350);

  /// الحركات، التنوين، الشدة، السكون، الألف الخنجرية، علامات الوقف والضبط العثماني، التطويل.
  static final RegExp _marks = RegExp('[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]');

  /// صيغ لفظ الجلالة على الهيكل المجرد من التشكيل:
  ///   الله / لله / اللهم
  /// مسبوقة اختيارياً بحرف واحد أو اثنين من:
  ///   و ف (عطف) · ب ك ل ت (جر وقسم) · أ / ء (استفهام) · وب فب أب أفب ول فل وت
  /// أمثلة: ٱللَّهُ، لِلَّهِ، بِٱللَّهِ، وَٱللَّهِ، فَبِٱللَّهِ، تَٱللَّهِ، وَتَٱللَّهِ،
  ///        أَبِٱللَّهِ، ءَآللَّهُ، كَٱللَّهِ، وَلِلَّهِ، فَلِلَّهِ، ٱللَّهُمَّ
  static final RegExp _jalalah = RegExp(
    r'^(?:ء|ا|و|ف|ب|ت|ك|ل|وب|فب|اف|افب|اب|ول|فل|وت)?(?:الله|لله|اللهم)$',
  );

  /// أي تتابع من غير المسافات (المسافة العادية والمسافة غير القابلة للكسر U+00A0 وغيرهما).
  static final RegExp _word = RegExp(r'\S+');

  /// هيكل الكلمة: بلا تشكيل، والألفات (ٱ آ أ إ) ← ا.
  static String skeleton(String word) => word
      .replaceAll(_marks, '')
      .replaceAll('ٱ', 'ا')
      .replaceAll('آ', 'ا')
      .replaceAll('أ', 'ا')
      .replaceAll('إ', 'ا');

  /// هل الكلمة (بتشكيلها العثماني أو الإملائي) لفظ جلالة؟
  static bool isJalalah(String word) => _jalalah.hasMatch(skeleton(word));

  /// يبني TextSpan للآية: الكلمات العادية بنمط [style]، ولفظ الجلالة بلونه.
  /// إذا كان [enabled] = false يعاد النص كما هو في span واحد.
  /// [recognizer] (مثل الضغط المطوّل) يُضاف لكل جزء من الآية، لأن Flutter
  /// يمرر اللمس إلى أعمق span فقط.
  static TextSpan build(
    String text, {
    required TextStyle style,
    required Brightness brightness,
    bool enabled = true,
    GestureRecognizer? recognizer,
  }) {
    if (!enabled) return TextSpan(text: text, style: style, recognizer: recognizer);

    final highlight = style.copyWith(
      color: brightness == Brightness.dark ? darkColor : lightColor,
    );
    final spans = <TextSpan>[];
    final plain = StringBuffer();
    var cursor = 0;

    void flushPlain() {
      if (plain.isEmpty) return;
      spans.add(TextSpan(text: plain.toString(), recognizer: recognizer));
      plain.clear();
    }

    for (final m in _word.allMatches(text)) {
      plain.write(text.substring(cursor, m.start)); // الفواصل كما هي
      final word = m.group(0)!;
      if (isJalalah(word)) {
        flushPlain();
        spans.add(TextSpan(text: word, style: highlight, recognizer: recognizer));
      } else {
        plain.write(word);
      }
      cursor = m.end;
    }
    plain.write(text.substring(cursor));
    flushPlain();

    return TextSpan(style: style, children: spans);
  }
}
