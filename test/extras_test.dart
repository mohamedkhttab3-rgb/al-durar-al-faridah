// اختبارات بيانات: التفسير الميسر، تخريج الأذكار، الأدعية والأسماء والمناسك.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:al_durar_al_faridah/features/extras/extras_repository.dart';
import 'package:al_durar_al_faridah/features/azkar/data/azkar_models.dart';
import 'package:al_durar_al_faridah/features/quran/data/quran_models.dart';

void main() {
  final surahs = parseQuran(File('assets/data/quran.json').readAsStringSync());

  test('التفسير الميسر: تفسير لكل آية من 6236 وبعدد آيات كل سورة', () {
    final data = jsonDecode(File('assets/data/tafsir_muyassar.json').readAsStringSync()) as Map;
    final list = data['surahs'] as List;
    expect(list.length, 114);
    var total = 0;
    for (var i = 0; i < 114; i++) {
      final ayat = list[i] as List;
      expect(ayat.length, surahs[i].ayahCount, reason: 'سورة ${i + 1}');
      for (final t in ayat) {
        expect((t as String).trim(), isNotEmpty);
        total++;
      }
    }
    expect(total, 6236);
  });

  test('حصن المسلم: 132 باباً وأغلب الأذكار بتخريجها', () {
    final cats = parseAzkar(File('assets/data/azkar.json').readAsStringSync());
    expect(cats.length, 132);
    final items = cats.expand((c) => c.items).toList();
    expect(items.length, 267);
    expect(items.where((z) => z.reference.isNotEmpty).length, greaterThan(240));
  });

  test('extras.json: 99 اسماً، والأدعية القرآنية مطابقة لنص المصحف', () {
    final data = parseExtras(File('assets/data/extras.json').readAsStringSync())!;
    expect(data.names.length, 99);
    expect(data.names.toSet().length, 99);
    expect(data.quranDuas.length, greaterThan(40));
    for (final q in data.quranDuas) {
      final s = surahs[q.surah - 1];
      final expected = [for (var a = q.from; a <= q.to; a++) s.ayahs[a - 1].text].join(' ');
      expect(q.text, expected, reason: '${q.surah}:${q.from}');
    }
    final cats = {for (final c in parseAzkar(File('assets/data/azkar.json').readAsStringSync())) c.id};
    for (final id in data.propheticChapters) {
      expect(cats.contains(id), isTrue);
    }
    expect(data.hajj.length, 2);
    for (final sec in data.hajj) {
      for (final st in sec.steps) {
        for (final id in st.chapters) {
          expect(cats.contains(id), isTrue, reason: st.title);
        }
        for (final a in st.ayat) {
          final s = surahs[a.surah - 1];
          expect(a.text, [for (var k = a.from; k <= a.to; k++) s.ayahs[k - 1].text].join(' '));
        }
      }
    }
  });
}
