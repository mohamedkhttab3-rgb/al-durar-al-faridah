// اختبارات بيانات: التفسير الميسر، تخريج الأذكار، الأدعية والأسماء والمناسك.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:al_durar_al_faridah/features/extras/extras_repository.dart';
import 'package:al_durar_al_faridah/features/azkar/data/azkar_models.dart';
import 'package:al_durar_al_faridah/features/quran/data/mushaf_v2.dart';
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
    // معنى لكل اسم (من «شأن الدعاء» للخطابي)
    expect(data.namesMeanings.length, 99);
    expect(data.namesMeanings.every((m) => m.trim().length > 10), isTrue);
    expect(data.namesMeaningsSource, contains('الخطابي'));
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

  test('مصحف المدينة (QCF V2): 604 صفحات، كل الآيات، والتلوين بالأحمر مع الاستثناءات', () {
    final v2 = parseMushafV2(File('assets/data/mushaf_v2.json').readAsStringSync())!;
    expect(v2.pages.length, 604);
    final seen = <(int, int)>{};
    var red = 0;
    final redBy = <(int, int), int>{};
    for (var p = 0; p < 604; p++) {
      expect(v2.pages[p].length, p < 2 ? 8 : 15, reason: 'صفحة ${p + 1}');
      for (final l in v2.pages[p]) {
        for (final w in l.words) {
          seen.add((w.surah, w.ayah));
          if (w.red) {
            red++;
            redBy[(w.surah, w.ayah)] = (redBy[(w.surah, w.ayah)] ?? 0) + 1;
          }
        }
      }
    }
    expect(seen.length, 6236);
    expect(red, 2704 + 91 + 959);
    // الكهف 294: «ربنا ءاتنا» (18:10) و«بربهم» (18:13) و«ربنا رب» (18:14) ملوّنة
    expect(redBy[(18, 10)], 1);
    expect(redBy[(18, 13)], 1);
    expect(redBy[(18, 14)], 2);
    // «إنه ربي أحسن مثواي» (12:23) = العزيز: «الله» فقط ملوّن في «معاذ الله»
    expect(redBy[(12, 23)], 1);
    // «أنا ربكم الأعلى» (79:24) من قول فرعون: غير ملوّن
    expect(redBy[(79, 24)], isNull);
    // صفحات بداية الآيات
    expect(v2.pageOf(1, 1), 1);
    expect(v2.pageOf(18, 1), 293);
    expect(v2.pageOf(114, 6), 604);
  });
}
