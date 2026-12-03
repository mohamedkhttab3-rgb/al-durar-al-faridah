import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

enum LoadStatus { loading, ready, empty, error }

/// يقرأ ملف JSON من الأصول ويحلله في Isolate منفصل عبر [parser].
/// يعيد `null` إذا كان الملف غير موجود أو فارغاً.
Future<T?> loadAssetInBackground<T>(String path, T Function(String raw) parser) async {
  final String raw;
  try {
    raw = await rootBundle.loadString(path);
  } on FlutterError {
    return null; // الملف غير موجود في الأصول
  }
  if (raw.trim().isEmpty) return null;
  return compute(parser, raw);
}

/// قراءة متسامحة للقيم من JSON.
int asInt(Object? v, [int fallback = 0]) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v.trim()) ?? fallback;
  return fallback;
}

String asString(Object? v) => v == null ? '' : v.toString().trim();

/// jsonDecode مع تجاهل علامة BOM في أول الملف إن وُجدت.
Object? jsonDecodeTolerant(String raw) =>
    jsonDecode(raw.startsWith('\uFEFF') ? raw.substring(1) : raw);
