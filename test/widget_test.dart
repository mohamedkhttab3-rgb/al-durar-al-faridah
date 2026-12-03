// اختبارات وحدة للمنطق الحساس: تطبيع البحث، تمييز لفظ الجلالة، وقراءة ملفات البيانات.
// التشغيل:  flutter test

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:al_durar_al_faridah/core/l10n/strings.dart';
import 'package:al_durar_al_faridah/core/utils/arabic_text.dart';
import 'package:al_durar_al_faridah/features/azkar/data/azkar_models.dart';
import 'package:al_durar_al_faridah/features/hadith/data/hadith_models.dart';
import 'package:al_durar_al_faridah/features/quran/data/quran_models.dart';
import 'package:al_durar_al_faridah/features/quran/utils/jalalah_highlighter.dart';

void main() {
  group('ArabicText.normalize', () {
    test('يزيل التشكيل ويوحّد الألفات', () {
      expect(ArabicText.normalize('ٱلرَّحْمَٰنِ'), 'الرحمن');
      expect(ArabicText.normalize('إِنَّ'), 'ان');
      expect(ArabicText.normalize('آمَنُوا'), 'امنوا');
    });

    test('يوحّد التاء المربوطة والألف المقصورة والهمزات على الواو والياء', () {
      expect(ArabicText.normalize('الصلاة'), ArabicText.normalize('الصلاه'));
      expect(ArabicText.normalize('موسى'), 'موسي');
      expect(ArabicText.normalize('مؤمن'), 'مومن');
      expect(ArabicText.normalize('سئل'), 'سيل');
    });

    test('الأرقام العربية', () {
      expect(ArabicText.digits(114), '١١٤');
      expect(ArabicText.stripTrailingAyahNumber('بِسۡمِ ٱللَّهِ ١'), 'بِسۡمِ ٱللَّهِ');
    });

    test('صيغ العدد', () {
      expect(ArabicText.ayahs(1), 'آية واحدة');
      expect(ArabicText.ayahs(2), 'آيتان');
      expect(ArabicText.ayahs(7), '٧ آيات');
      expect(ArabicText.ayahs(286), '٢٨٦ آية');
      final ar = S.forCode('ar');
      final en = S.forCode('en');
      expect(ar.repetitions(3), '٣ مرات');
      expect(ar.repetitions(100), '١٠٠ مرة');
      expect(en.repetitions(1), 'once');
      expect(en.repetitions(33), '33 times');
      expect(en.ayahs(7), '7 verses');
      expect(ar.appName, 'الدُّرَر الفريدة');
      expect(ArabicText.latinKey('Al-Fātiḥah'), 'alfatihah');
    });
  });

  group('JalalahHighlighter', () {
    test('يطابق صيغ لفظ الجلالة', () {
      for (final w in [
        'ٱللَّهُ', 'ٱللَّهِ', 'ٱللَّهَ', 'اللَّهُ', 'اللَّهِ', 'اللَّهَ', //
        'لِلَّهِ', 'بِٱللَّهِ', 'وَٱللَّهِ', 'فَبِٱللَّهِ', 'تَٱللَّهِ', 'وَتَٱللَّهِ', //
        'أَٱللَّهُ', 'ءَآللَّهُ', 'كَٱللَّهِ', 'وَلِلَّهِ', 'فَلِلَّهِ', 'ٱللَّهُمَّ', 'اللَّهُمَّ', //
        'ٱللَّهِۚ', // مع علامة وقف
      ]) {
        expect(JalalahHighlighter.isJalalah(w), isTrue, reason: w);
      }
    });

    test('لا يلوّن الكلمات المشابهة', () {
      for (final w in [
        'ٱلَّٰتِي', 'ٱلَّٰٓـِٔي', 'اللائي', 'اللات', 'ٱللَّهۡوِ', 'ٱللَّهَبِ', 'لِلۡهُدَىٰ', 'ظِلَٰلُهُۥ', 'إِلَٰهٗ', //
      ]) {
        expect(JalalahHighlighter.isJalalah(w), isFalse, reason: w);
      }
    });

    test('يحافظ على النص كاملاً عند التقسيم', () {
      const ayah = 'ٱللَّهُ لَآ إِلَٰهَ إِلَّا هُوَ\u00A0٢٥٥'; // \u00A0 = مسافة غير قابلة للكسر كما في نص المجمع
      final span = JalalahHighlighter.build(
        ayah,
        style: const TextStyle(),
        brightness: Brightness.light,
      );
      expect(span.toPlainText(), ayah);
      final colored = span.children!.whereType<TextSpan>().where((s) => s.style?.color != null);
      expect(colored.map((s) => s.text).toList(), ['ٱللَّهُ']);
    });
  });

  group('قراءة ملفات البيانات', () {
    test('quran.json', () {
      const raw = '{"surahs":[{"n":1,"name":"الفاتحة","en":"Al-Fatihah","type":"meccan",'
          '"ayahs":[{"n":1,"t":"نص ١","s":"نص","p":1,"j":1},{"n":2,"t":"نص ٢","s":"نص","p":1,"j":1}]}]}';
      final surahs = parseQuran(raw);
      expect(surahs.length, 1);
      expect(surahs.first.isMeccan, isTrue);
      expect(surahs.first.ayahCount, 2);
    });

    test('azkar.json', () {
      const raw = '{"categories":[{"id":1,"title":"باب","title_en":"Chapter",'
          '"items":[{"text":"ذكر","text_en":"Zikr","count":"3"},{"text":"","count":1}]}]}';
      final cats = parseAzkar(raw);
      expect(cats.single.items.single.count, 3);
      expect(cats.single.items.single.textEn, 'Zikr');
      expect(cats.single.displayTitle(false), 'Chapter');
    });

    test('hadith_1000.json', () {
      const raw = '{"hadiths":[{"id":1,"number":5,"chapter":"باب","chapter_en":"Book","text":"نص الحديث",'
          '"text_en":"Text","narrator":"أبو هريرة","narrator_en":"Abu Hurairah reported:",'
          '"narrator_phrase":"عن أبي هريرة رضي الله عنه","source":"صحيح مسلم"}]}';
      final h = parseHadiths(raw).single;
      expect(h.narratorPhrase, 'عن أبي هريرة رضي الله عنه');
      expect(h.reference(true), 'رياض الصالحين (٥)');
      expect(h.reference(false), 'Riyad as-Salihin #5');
      expect(h.sourceLabel(false), 'Sahih Muslim');
      expect(h.searchText.contains('ابو هريره'), isTrue);
      expect(h.searchText.contains('abu hurairah'), isTrue);
    });
  });
}
