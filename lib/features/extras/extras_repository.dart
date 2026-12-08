import 'package:flutter/foundation.dart';

import '../../core/constants.dart';
import '../../core/data/load_status.dart';

/// مقطع قرآني (آية أو آيات متتالية) بنصه من مصحف المدينة.
class QuranPassage {
  const QuranPassage(this.surah, this.from, this.to, this.text);

  final int surah;
  final int from;
  final int to;
  final String text;
}

class HajjStep {
  const HajjStep(this.title, this.text, this.chapters, this.ayat);

  final String title;
  final String text;

  /// أبواب حصن المسلم المرتبطة (تُعرض أذكارها بنصها).
  final List<int> chapters;
  final List<QuranPassage> ayat;
}

class HajjSection {
  const HajjSection(this.title, this.steps);

  final String title;
  final List<HajjStep> steps;
}

class ExtrasData {
  const ExtrasData({
    required this.quranDuas,
    required this.propheticChapters,
    required this.names,
    required this.namesNote,
    required this.namesSource,
    required this.namesMeanings,
    required this.namesMeaningsSource,
    required this.hajjIntro,
    required this.hajjReferences,
    required this.hajj,
  });

  final List<QuranPassage> quranDuas;
  final List<int> propheticChapters;
  final List<String> names;
  final String namesNote;
  final String namesSource;

  /// معنى كل اسم (بالترتيب نفسه) من «شأن الدعاء» للخطابي.
  final List<String> namesMeanings;
  final String namesMeaningsSource;
  final String hajjIntro;
  final List<String> hajjReferences;
  final List<HajjSection> hajj;
}

QuranPassage _passage(Map m) => QuranPassage(asInt(m['s']), asInt(m['from']), asInt(m['to']), asString(m['text']));

/// يحلل extras.json (الناتج من tools/build_extras.py). يُستدعى داخل Isolate.
ExtrasData? parseExtras(String raw) {
  final d = jsonDecodeTolerant(raw);
  if (d is! Map) return null;
  final names = d['names'] as Map? ?? const {};
  final hajj = d['hajj'] as Map? ?? const {};
  return ExtrasData(
    quranDuas: [for (final q in (d['quran_duas'] as List? ?? const [])) _passage(q as Map)],
    propheticChapters: [for (final c in (d['prophetic_chapters'] as List? ?? const [])) asInt(c)],
    names: [for (final n in (names['list'] as List? ?? const [])) n.toString()],
    namesNote: asString(names['note']),
    namesSource: asString(names['source']),
    namesMeanings: [for (final m in (names['meanings'] as List? ?? const [])) m.toString()],
    namesMeaningsSource: asString(names['meaningsSource']),
    hajjIntro: asString(hajj['intro']),
    hajjReferences: [for (final r in (hajj['references'] as List? ?? const [])) r.toString()],
    hajj: [
      for (final sec in (hajj['sections'] as List? ?? const []))
        HajjSection(asString((sec as Map)['title']), [
          for (final st in (sec['steps'] as List? ?? const []))
            HajjStep(
              asString((st as Map)['title']),
              asString(st['text']),
              [for (final c in (st['chapters'] as List? ?? const [])) asInt(c)],
              [for (final a in (st['ayat'] as List? ?? const [])) _passage(a as Map)],
            ),
        ]),
    ],
  );
}

/// الأدعية وأسماء الله الحسنى والمناسك (assets/data/extras.json)، تُحمَّل عند أول طلب.
class ExtrasRepository extends ChangeNotifier {
  ExtrasData? data;
  LoadStatus status = LoadStatus.loading;
  Future<void>? _loading;

  Future<void> ensureLoaded() => _loading ??= _load();

  Future<void> _load() async {
    try {
      data = await loadAssetInBackground<ExtrasData?>(DataAssets.extras, parseExtras);
      status = data == null ? LoadStatus.empty : LoadStatus.ready;
    } catch (_) {
      status = LoadStatus.error;
    }
    notifyListeners();
  }
}
