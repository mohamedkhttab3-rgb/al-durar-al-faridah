import 'package:flutter/widgets.dart';

import '../utils/arabic_text.dart';

/// نصوص الواجهة بالعربية والإنجليزية في مكان واحد.
/// الاستخدام: `final s = S.of(context);` ثم `s.home` …
class S {
  const S._(this.isAr);

  /// العربية؟ (وإلا فالإنجليزية)
  final bool isAr;

  static S of(BuildContext context) => S._(Localizations.localeOf(context).languageCode == 'ar');

  static S forCode(String code) => S._(code == 'ar');

  String _t(String ar, String en) => isAr ? ar : en;

  /// الأرقام: هندية في العربية، لاتينية في الإنجليزية.
  String n(Object value) => isAr ? ArabicText.digits(value) : '$value';

  String pct(double fraction) => isAr ? '${n((fraction * 100).round())}٪' : '${(fraction * 100).round()}%';

  // ───────────── عام ─────────────
  String get appName => _t('الدُّرَر الفريدة', 'Al-Durar Al-Faridah');
  String get tagline => _t('القرآن الكريم • الأذكار • الحديث', 'Quran • Azkar • Hadith');
  String get loading => _t('جارٍ التحميل…', 'Loading…');
  String get dataUnavailable => _t('البيانات غير متوفرة', 'Data unavailable');
  String get settings => _t('الإعدادات', 'Settings');
  String get lightMode => _t('الوضع النهاري', 'Light mode');
  String get darkMode => _t('الوضع الليلي', 'Dark mode');
  String get fontSize => _t('حجم الخط', 'Font size');
  String get readingFontSize => _t('حجم خط القراءة', 'Reading font size');
  String get language => _t('اللغة', 'Language');
  String get switchLanguage => _t('English', 'العربية');
  String get cancel => _t('إلغاء', 'Cancel');
  String get ok => _t('حسناً', 'OK');
  String get copy => _t('نسخ', 'Copy');
  String get share => _t('مشاركة', 'Share');
  String get shareAsImage => _t('مشاركة كصورة', 'Share as image');
  String get shareAsText => _t('مشاركة كنص', 'Share as text');
  String get shareImageTitle => _t('مشاركة كبطاقة مصوّرة', 'Share as image card');
  String get shareImageButton => _t('مشاركة الصورة', 'Share image');
  String get shareImageFailed => _t('تعذّرت مشاركة الصورة', 'Could not share the image');
  String get translation => _t('الترجمة', 'Translation');

  // ───────────── التنقل والرئيسية ─────────────
  String get home => _t('الرئيسية', 'Home');
  String get quran => _t('المصحف', 'Quran');
  String get azkar => _t('الأذكار', 'Azkar');
  String get hadith => _t('الأحاديث', 'Hadith');
  String get tasbih => _t('السبحة', 'Tasbih');
  String get reminders => _t('التذكير', 'Reminders');
  String get about => _t('عن التطبيق', 'About');
  String get goodMorning => _t('صباح الخير', 'Good morning');
  String get goodEvening => _t('مساء الخير', 'Good evening');
  String get continueReading => _t('متابعة القراءة', 'Continue reading');
  String get startReading => _t('ابدأ القراءة', 'Start reading');
  String get fromFatiha => _t('من سورة الفاتحة', 'From Surah Al-Fatihah');
  String get todaysAzkar => _t('أذكار اليوم', "Today's azkar");
  String get hadithOfTheDay => _t('حديث اليوم', 'Hadith of the day');
  String get readHadith => _t('اقرأ الحديث', 'Read hadith');
  String get completedToday => _t('أتممتها اليوم، تقبّل الله منك', 'Completed today — may Allah accept it from you');
  String doneContinue(double p) => _t('اكتمل ${pct(p)} — تابع', '${pct(p)} done — continue');
  String get fromHisn => _t('من كتاب حصن المسلم', 'From Hisn al-Muslim');

  // ───────────── المصحف ─────────────
  String get holyQuran => _t('المصحف الشريف', 'The Holy Quran');
  String get loadingQuran => _t('جارٍ تحميل المصحف…', 'Loading the Quran…');
  String get quranMissing => _t('ملف المصحف غير موجود', 'Quran file is missing');
  String get quranMissingHint =>
      _t('أضف الملف assets/data/quran.json (انظر ملف README).', 'Add assets/data/quran.json (see README).');
  String get quranError => _t('تعذّر قراءة ملف المصحف', 'Could not read the Quran file');
  String get searchQuranHint =>
      _t('ابحث باسم السورة أو بكلمة من الآيات', 'Search a surah name, or Arabic words of a verse');
  String get bookmark => _t('العلامة المرجعية', 'Bookmark');
  String get surahIndex => _t('فهرس السور', 'Surahs');
  String get surahs => _t('السور', 'Surahs');
  String versesCount(int count) => _t('الآيات (${n(count)})', 'Verses (${n(count)})');
  String versesFirst(int count) => _t('الآيات (أول ${n(count)} نتيجة)', 'Verses (first ${n(count)} results)');
  String get noResults => _t('لا توجد نتائج مطابقة', 'No matching results');
  String get typeTwoLetters =>
      _t('اكتب حرفين على الأقل للبحث في الآيات', 'Type at least two letters to search the verses');
  String revelation(bool meccan) => meccan ? _t('مكية', 'Meccan') : _t('مدنية', 'Medinan');
  String ayahs(int count) => isAr ? ArabicText.ayahs(count) : (count == 1 ? '1 verse' : '$count verses');
  String surahAyahs(int count) => _t('آياتها ${n(count)}', '$count verses');
  String pageShort(int page) => _t('ص ${n(page)}', 'p. $page');
  String surahTitle(String name) => _t('سورة $name', 'Surah $name');
  String ayahPage(int ayah, int page) => _t('الآية ${n(ayah)} • صفحة ${n(page)}', 'Verse $ayah • Page $page');
  String surahAyahPage(String surah, int ayah, int page) =>
      _t('سورة $surah • الآية ${n(ayah)} • صفحة ${n(page)}', 'Surah $surah • Verse $ayah • Page $page');
  String surahAyah(String surah, int ayah) =>
      _t('سورة $surah • الآية ${n(ayah)}', 'Surah $surah • Verse $ayah');
  String juzPage(int juz, int page) => _t('الجزء ${n(juz)} • صفحة ${n(page)}', 'Juz $juz • Page $page');
  String bookmarkAt(int ayah) => _t('العلامة (${n(ayah)})', 'Bookmark ($ayah)');
  String get highlightOn => _t('تلوين لفظ الجلالة', 'Highlight the name of Allah');
  String get highlightOff => _t('إيقاف تلوين لفظ الجلالة', 'Turn off highlighting');
  String get saveBookmark => _t('حفظ كعلامة مرجعية', 'Save as bookmark');
  String get removeBookmark => _t('إزالة العلامة المرجعية', 'Remove bookmark');
  String get copyVerse => _t('نسخ الآية', 'Copy verse');
  String get shareVerseImage => _t('مشاركة الآية كبطاقة مصوّرة', 'Share verse as image card');
  String get bookmarkRemoved => _t('أُزيلت العلامة المرجعية', 'Bookmark removed');
  String bookmarkSaved(int ayah) => _t('حُفظت العلامة عند الآية ${n(ayah)}', 'Bookmark saved at verse $ayah');
  String get verseCopied => _t('نُسخت الآية', 'Verse copied');
  String get allahSays => _t('قال الله تعالى', 'The Holy Quran');
  String previousSurah(String name) => _t('السابقة: $name', 'Previous: $name');
  String nextSurah(String name) => _t('التالية: $name', 'Next: $name');
  String get surahUnavailable => _t('السورة غير متوفرة', 'Surah not available');

  // ───────────── الأذكار ─────────────
  String get azkarTitle => _t('الأذكار', 'Azkar');
  String get loadingAzkar => _t('جارٍ تحميل الأذكار…', 'Loading azkar…');
  String get azkarMissing => _t('ملف الأذكار غير موجود', 'Azkar file is missing');
  String get azkarMissingHint =>
      _t('أضف الملف assets/data/azkar.json (انظر ملف README).', 'Add assets/data/azkar.json (see README).');
  String get azkarError => _t('تعذّر قراءة ملف الأذكار', 'Could not read the azkar file');
  String get azkarReminders => _t('تذكير الأذكار', 'Azkar reminders');
  String get morningAzkar => _t('أذكار الصباح', 'Morning azkar');
  String get eveningAzkar => _t('أذكار المساء', 'Evening azkar');
  String get afterPrayerAzkar => _t('أذكار بعد الصلاة', 'After-prayer azkar');
  String get sleepAzkar => _t('أذكار النوم', 'Sleep azkar');
  String get morningEveningNote => _t(
        'في كتاب «حصن المسلم» أذكار الصباح والمساء باب واحد. ما بين المعقوفين [ ] هو ما يُقال في المساء بدل لفظ الصباح.',
        'In Hisn al-Muslim, the morning and evening azkar are one chapter. Text in square brackets [ ] is said in the evening instead of the morning wording.',
      );
  String get allHisnChapters => _t('جميع أبواب حصن المسلم', 'All chapters of Hisn al-Muslim');
  String get searchChaptersHint =>
      _t('ابحث في الأبواب (السفر، المطر، الهم…)', 'Search chapters (travel, rain, distress…)');
  String adhkarCount(int count) => isAr
      ? ArabicText.count(count, one: 'ذكر واحد', two: 'ذكران', few: 'أذكار', many: 'ذكراً')
      : (count == 1 ? '1 supplication' : '$count supplications');
  String wasReset(String title) => _t('أُعيد ضبط $title', '$title reset');
  String get resetCounter => _t('إعادة ضبط العداد', 'Reset counter');
  String get resetCounters => _t('إعادة ضبط العدادات', 'Reset counters');
  String resetConfirm(String title) =>
      _t('سيبدأ العدّ في «$title» من جديد.', 'Counting in “$title” will start over.');
  String get reset => _t('إعادة الضبط', 'Reset');
  String get completedTodayShort => _t('اكتمل اليوم ✓', 'Completed today ✓');
  String percentDone(double p) => _t('اكتمل ${pct(p)}', '${pct(p)} done');
  String get notStarted => _t('لم تبدأ بعد', 'Not started yet');
  String get digitalTasbih => _t('السبحة الإلكترونية', 'Digital tasbih');
  String currentCount(int c) => _t('العدد الحالي: ${n(c)}', 'Current count: $c');
  String completedTitle(String title) => _t('أتممت $title', 'You completed $title');
  String get mayAllahAccept => _t('تقبّل الله منك', 'May Allah accept it from you');
  String get startAgain => _t('البدء من جديد', 'Start again');
  String doneOf(int done, int total) => _t('أنجزت ${n(done)} من ${n(total)}', '$done of $total done');
  String zikrOf(int i, int total) => _t('الذكر ${n(i)} من ${n(total)}', '$i of $total');
  String repetitions(int count) => isAr
      ? ArabicText.count(count, one: 'مرة واحدة', two: 'مرتان', few: 'مرات', many: 'مرة')
      : (count == 1 ? 'once' : count == 2 ? 'twice' : '$count times');
  String sayTimes(int count) => _t('يُقال ${repetitions(count)}', 'Say it ${repetitions(count)}');
  String get zikrCopied => _t('نُسخ الذكر', 'Copied');
  String get hisnAlMuslim => _t('حصن المسلم', 'Hisn al-Muslim');

  // التذكير
  String get on => _t('مفعّل', 'On');
  String get off => _t('غير مفعّل', 'Off');
  String get reminderTime => _t('وقت التذكير', 'Reminder time');
  String get morningReminderTime => _t('وقت تذكير أذكار الصباح', 'Morning reminder time');
  String get eveningReminderTime => _t('وقت تذكير أذكار المساء', 'Evening reminder time');
  String get permissionDenied =>
      _t('لم يُمنح إذن الإشعارات. فعّله من إعدادات الجهاز.', 'Notification permission was not granted. Enable it in your device settings.');
  String get reminderOn => _t('فُعّل التذكير اليومي', 'Daily reminder turned on');
  String get reminderOff => _t('أُوقف التذكير', 'Reminder turned off');
  String get reminderInfo => _t(
        'يصلك إشعار يومي في الوقت المحدد حتى لو كان التطبيق مغلقاً، دون الحاجة إلى إنترنت. قد يتأخر الإشعار دقائق قليلة بسبب نظام توفير الطاقة في الجهاز.',
        'You will get a daily notification at the chosen time, even when the app is closed and without internet. It may arrive a few minutes late because of battery saving.',
      );
  String get notifMorningTitle => _t('أذكار الصباح', 'Morning azkar');
  String get notifMorningBody => _t('حان وقت أذكار الصباح', 'It is time for your morning azkar');
  String get notifEveningTitle => _t('أذكار المساء', 'Evening azkar');
  String get notifEveningBody => _t('حان وقت أذكار المساء', 'It is time for your evening azkar');
  String get notifChannel => _t('تذكير الأذكار', 'Azkar reminders');
  String get notifChannelDesc =>
      _t('تذكير يومي بأذكار الصباح والمساء', 'Daily reminder for the morning and evening azkar');

  // ───────────── الأحاديث ─────────────
  String get propheticHadith => _t('الأحاديث النبوية', 'Prophetic Hadith');
  String get loadingHadith => _t('جارٍ تحميل الأحاديث…', 'Loading hadith…');
  String get hadithMissing => _t('ملف الأحاديث غير موجود', 'Hadith file is missing');
  String get hadithMissingHint => _t('أضف الملف assets/data/hadith_1000.json (انظر ملف README).',
      'Add assets/data/hadith_1000.json (see README).');
  String get hadithError => _t('تعذّر قراءة ملف الأحاديث', 'Could not read the hadith file');
  String get searchHadithHint => _t('ابحث في نص الحديث أو اسم الصحابي', 'Search hadith text or narrator');
  String get allHadith => _t('كل الأحاديث', 'All hadith');
  String favoritesCount(int c) => _t('المفضلة (${n(c)})', 'Favorites ($c)');
  String get allChapters => _t('كل الأبواب', 'All chapters');
  String get noFavorites => _t('لا توجد أحاديث في المفضلة بعد', 'No favorites yet');
  String get noHadithResults => _t('لا توجد نتائج', 'No results');
  String hadithCount(int c) => _t('عدد الأحاديث: ${n(c)}', '$c hadith');
  String get addFavorite => _t('إضافة للمفضلة', 'Add to favorites');
  String get removeFavorite => _t('إزالة من المفضلة', 'Remove from favorites');
  String hadithNumber(int id) => _t('الحديث ${n(id)}', 'Hadith $id');
  String get narrator => _t('الراوي', 'Narrator');
  String get takhrij => _t('التخريج', 'Source');
  String get reference => _t('المرجع', 'Reference');
  String get favorite => _t('المفضلة', 'Favorite');
  String get inFavorites => _t('في المفضلة', 'Saved');
  String get shareText => _t('مشاركة نص', 'Share text');
  String get shareImage => _t('مشاركة صورة', 'Share image');
  String get hadithCopied => _t('نُسخ الحديث مع تخريجه', 'Hadith copied with its source');
  String get hadithTooLong =>
      _t('الحديث طويل على البطاقة المصوّرة، شاركه كنص', 'This hadith is too long for an image card — share it as text');
  String get hadithHeader => _t('حديث شريف', 'Hadith');

  // ───────────── السبحة ─────────────
  String get resetTasbih => _t('تصفير العداد', 'Reset counter');
  String get addZikr => _t('إضافة ذكر', 'Add a zikr');
  String get typeZikr => _t('اكتب الذكر', 'Type the zikr');
  String get add => _t('إضافة', 'Add');
  String get deleteZikr => _t('حذف الذكر', 'Delete zikr');
  String deleteZikrConfirm(String z) => _t('حذف «$z» من قائمتك؟', 'Delete “$z” from your list?');
  String get delete => _t('حذف', 'Delete');
  String get newZikr => _t('ذكر جديد', 'New zikr');
  String get tapAnywhere => _t('اضغط في أي مكان للتسبيح', 'Tap anywhere to count');
  String round(int r, int c, int t) =>
      _t('الدورة ${n(r)} • ${n(c)} من ${n(t)}', 'Round $r • $c of $t');
  String get noLimit => _t('بلا حد', 'No limit');
  String total(int t) => _t('المجموع الكلي: ${n(t)}', 'Total: $t');
  String get longPressToDelete =>
      _t('اضغط مطولاً على ذكر أضفته لحذفه', 'Long-press a zikr you added to delete it');

  // ───────────── الإعدادات ─────────────
  String get appearance => _t('المظهر', 'Appearance');
  String get light => _t('نهاري', 'Light');
  String get dark => _t('ليلي', 'Dark');
  String get system => _t('تلقائي', 'System');
  String get reading => _t('القراءة', 'Reading');
  String get jalalahTitle => _t('مصحف الجلالة', 'Highlight the name of Allah');
  String get jalalahSubtitle =>
      _t('تلوين لفظ الجلالة وصيغه في المصحف', 'Color the name of Allah (الله) in the Mushaf');
  String get keepScreenOn => _t('إبقاء الشاشة مضاءة', 'Keep screen on');
  String get keepScreenOnSubtitle =>
      _t('أثناء قراءة المصحف والأذكار', 'While reading the Quran and azkar');
  String get notifications => _t('التنبيهات', 'Notifications');
  String get morningEveningReminders =>
      _t('تذكير أذكار الصباح والمساء', 'Morning & evening reminders');
  String get aboutApp => _t('عن تطبيق الدرر الفريدة', 'About Al-Durar Al-Faridah');
  String get sourcesAndPrivacy => _t('المصادر الشرعية وسياسة الخصوصية', 'Sources and privacy policy');
}
