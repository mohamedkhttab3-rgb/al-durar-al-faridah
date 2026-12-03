import '../../../core/data/load_status.dart';

/// مقطع من آية داخل سطر: كلمات الآية التي تقع في هذا السطر، و[end] إن كان رقم الآية يقع فيه.
class MushafSegment {
  const MushafSegment({required this.surah, required this.ayah, required this.words, required this.end});

  final int surah;
  final int ayah;
  final List<String> words;
  final bool end;
}

enum MushafLineKind { text, surahHeader, basmala, empty }

/// سطر من صفحة المصحف.
class MushafLine {
  const MushafLine.text(this.segments)
      : kind = MushafLineKind.text,
        surah = 0;
  const MushafLine.header(this.surah)
      : kind = MushafLineKind.surahHeader,
        segments = const [];
  const MushafLine.basmala(this.surah)
      : kind = MushafLineKind.basmala,
        segments = const [];
  const MushafLine.empty()
      : kind = MushafLineKind.empty,
        surah = 0,
        segments = const [];

  final MushafLineKind kind;

  /// رقم السورة لسطر العنوان أو البسملة.
  final int surah;
  final List<MushafSegment> segments;
}

class MushafPage {
  const MushafPage(this.number, this.lines);

  final int number;
  final List<MushafLine> lines;

  /// السور التي تظهر في الصفحة بالترتيب (من العناوين ومن مقاطع الآيات).
  List<int> get surahs {
    final out = <int>[];
    void add(int s) {
      if (s > 0 && (out.isEmpty || out.last != s)) out.add(s);
    }

    for (final l in lines) {
      if (l.kind == MushafLineKind.text) {
        for (final seg in l.segments) {
          add(seg.surah);
        }
      } else {
        add(l.surah);
      }
    }
    return out;
  }

  /// أول آية تظهر في الصفحة (للحفظ التلقائي لموضع القراءة).
  MushafSegment? get firstSegment {
    for (final l in lines) {
      if (l.kind == MushafLineKind.text && l.segments.isNotEmpty) return l.segments.first;
    }
    return null;
  }
}

/// يحلل mushaf_pages.json (الناتج من tools/build_mushaf_layout.py). يُستدعى داخل Isolate.
List<MushafPage> parseMushaf(String raw) {
  final decoded = jsonDecodeTolerant(raw);
  final pages = decoded is Map ? decoded['pages'] : decoded;
  if (pages is! List) return const [];
  final out = <MushafPage>[];
  for (var i = 0; i < pages.length; i++) {
    final lines = <MushafLine>[];
    for (final line in pages[i] as List) {
      final l = line as List;
      if (l.isEmpty) {
        lines.add(const MushafLine.empty());
      } else if (l.first is String) {
        final surah = asInt(l[1]);
        lines.add(l.first == 'H' ? MushafLine.header(surah) : MushafLine.basmala(surah));
      } else {
        lines.add(MushafLine.text([
          for (final seg in l)
            MushafSegment(
              surah: asInt((seg as List)[0]),
              ayah: asInt(seg[1]),
              words: List<String>.unmodifiable((seg[2] as List).map((w) => w.toString())),
              end: asInt(seg[3]) == 1,
            ),
        ]));
      }
    }
    out.add(MushafPage(i + 1, List.unmodifiable(lines)));
  }
  return List.unmodifiable(out);
}
