import 'package:flutter/widgets.dart';

import '../../features/prayer/prayer_logic.dart' show PrayerKind;
import '../utils/arabic_text.dart';
import '../utils/hijri_date.dart';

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
      _t('تذكير أذكار الصباح والمساء والذكر على مدار اليوم', 'Azkar & periodic dhikr reminders');
  String get aboutApp => _t('عن تطبيق الدرر الفريدة', 'About Al-Durar Al-Faridah');
  String get sourcesAndPrivacy => _t('المصادر الشرعية وسياسة الخصوصية', 'Sources and privacy policy');

  // ───────────── التاريخ الهجري ─────────────
  /// مثال: «٢٣ جمادى الآخرة ١٤٤٨ هـ» / «23 Jumada al-Akhirah 1448 AH».
  String hijri(HijriDate h) => isAr
      ? '${n(h.day)} ${h.monthName(true)} ${n(h.year)} هـ'
      : '${h.day} ${h.monthName(false)} ${h.year} AH';
  String get hijriAdjustTitle => _t('تعديل التاريخ الهجري', 'Hijri date adjustment');
  String hijriAdjustValue(int d) => d == 0
      ? _t('بلا تعديل (تقويم أم القرى)', 'No adjustment (Umm al-Qura)')
      : _t('${d > 0 ? '+' : '−'}${n(d.abs())} يوم', '${d > 0 ? '+' : '−'}${d.abs()} day${d.abs() == 1 ? '' : 's'}');

  // ───────────── مواقيت الصلاة ─────────────
  String get prayerTimes => _t('مواقيت الصلاة', 'Prayer times');
  String prayerName(PrayerKind k) => switch (k) {
        PrayerKind.fajr => _t('الفجر', 'Fajr'),
        PrayerKind.dhuhr => _t('الظهر', 'Dhuhr'),
        PrayerKind.asr => _t('العصر', 'Asr'),
        PrayerKind.maghrib => _t('المغرب', 'Maghrib'),
        PrayerKind.isha => _t('العشاء', 'Isha'),
      };
  String get sunrise => _t('الشروق', 'Sunrise');
  String get nextPrayerLabel => _t('الصلاة القادمة', 'Next prayer');
  String nextIn(String duration) => _t('بعد $duration', 'in $duration');
  String hoursMinutes(int h, int m) {
    if (h == 0) return _t('${n(m)} دقيقة', '$m min');
    if (m == 0) return _t('${n(h)} ساعة', '${h}h');
    return _t('${n(h)} ساعة و${n(m)} دقيقة', '${h}h ${m}m');
  }

  String get setLocationPrompt => _t('حدّد موقعك لعرض مواقيت الصلاة', 'Set your location to see prayer times');
  String get location => _t('الموقع', 'Location');
  String get useMyLocation => _t('استخدم موقعي الحالي (GPS)', 'Use my current location (GPS)');
  String get chooseCity => _t('اختيار مدينة', 'Choose a city');
  String get enterCoordinates => _t('إدخال الإحداثيات', 'Enter coordinates');
  String get latitude => _t('خط العرض', 'Latitude');
  String get longitude => _t('خط الطول', 'Longitude');
  String get locationName => _t('اسم المكان (اختياري)', 'Place name (optional)');
  String get save => _t('حفظ', 'Save');
  String get invalidCoordinates => _t('إحداثيات غير صالحة', 'Invalid coordinates');
  String get locationSaved => _t('تم حفظ الموقع', 'Location saved');
  String get gpsServiceOff => _t('خدمة الموقع (GPS) متوقفة في جهازك', 'Location services are turned off');
  String get gpsDenied => _t('لم يُمنح إذن الموقع', 'Location permission was not granted');
  String get gpsDeniedForever =>
      _t('إذن الموقع مرفوض نهائياً؛ فعّله من إعدادات التطبيق', 'Location permission is blocked; enable it in app settings');
  String get gpsFailed => _t('تعذّر تحديد الموقع، جرّب اختيار مدينة', 'Could not get your location — try choosing a city');
  String get searchCity => _t('ابحث عن مدينة…', 'Search for a city…');
  String get searchCountry => _t('ابحث عن دولة…', 'Search for a country…');
  String citiesCount(int n_) => _t('${n(n_)} مدينة', '$n_ cities');
  String get calculation => _t('طريقة الحساب', 'Calculation method');
  String get calculationAuto => _t('تلقائي حسب الدولة', 'Automatic (by country)');
  String get asrMadhab => _t('حساب العصر', 'Asr calculation');
  String get madhabAuto => _t('تلقائي', 'Automatic');
  String get madhabShafi => _t('الجمهور (ظل المثل)', 'Standard (Shafi‘i, Maliki, Hanbali)');
  String get madhabHanafi => _t('الحنفي (ظل المثلين)', 'Hanafi');
  String get usedMethod => _t('المستخدمة', 'In use');
  String get timesNote => _t(
      'الأوقات محسوبة فلكياً داخل الجهاز دون إنترنت، وتُعرض بتوقيت جهازك. قد تختلف دقيقة أو دقيقتين عن التقويم المحلي لبلدك، فاعتمد تقويم بلدك عند الاحتياط.',
      'Times are calculated on your device without internet and shown in your device time zone. They may differ by a minute or two from your local calendar — follow your local authority when in doubt.');

  // الأذان
  String get adhanTitleSetting => _t('تنبيه الأذان', 'Adhan alert');
  String get adhanSubtitle =>
      _t('إشعار عند دخول وقت كل صلاة (يعمل دون إنترنت)', 'A notification at each prayer time (works offline)');
  String get adhanSoundSetting => _t('تشغيل صوت الأذان', 'Play the adhan sound');
  String get adhanSoundMissing => _t(
      'ملف صوت الأذان غير مضمّن في هذه النسخة، فسيصدر إشعار بصوت النظام. (انظر README لإضافته)',
      'The adhan recording is not bundled in this build, so the notification uses the system sound. (See README to add it.)');
  String get adhanForPrayers => _t('الصلوات التي ينبَّه لها', 'Prayers to alert for');
  String get adhanTest => _t('تجربة الإشعار الآن', 'Test the notification now');
  String get adhanExactNeeded => _t(
      'لتنبيهك في الدقيقة نفسها اسمح للتطبيق بـ«المنبّهات والتذكيرات» من إعدادات النظام.',
      'To be alerted at the exact minute, allow “Alarms & reminders” for the app in system settings.');
  String get adhanExactAllow => _t('السماح', 'Allow');
  String get adhanChannel => _t('الأذان', 'Adhan');
  String get adhanChannelDesc => _t('تنبيه دخول وقت الصلاة', 'Prayer time alerts');
  String adhanTitle(String prayer) => _t('حان الآن وقت صلاة $prayer', 'It is time for $prayer prayer');
  String get countdownChannel => _t('العد التنازلي للصلاة', 'Next prayer countdown');
  String get countdownChannelDesc => _t('الوقت المتبقي على الأذان القادم', 'Time left until the next adhan');
  String countdownTitle(String prayer) => _t('باقي على صلاة $prayer', 'Time left until $prayer prayer');
  String get countdownBody => _t('الأذان بعد', 'Adhan in');
  String adhanBody(String place) => place.isEmpty ? _t('حيّ على الصلاة', 'Hayya ‘ala as-salah') : _t('حسب توقيت $place', 'According to $place');
  String get adhanTestTitle => _t('تجربة الأذان', 'Adhan test');
  String get adhanTestBody => _t('هكذا سيظهر تنبيه الأذان.', 'This is how the adhan alert will appear.');
  String get adhanEnabled => _t('تم تفعيل تنبيه الأذان', 'Adhan alerts are on');
  String get adhanDisabled => _t('تم إيقاف تنبيه الأذان', 'Adhan alerts are off');
  String get adhanNeedsLocation => _t('حدّد موقعك أولاً لتفعيل الأذان', 'Set your location first to enable the adhan');
  String get todayPrayerTimes => _t('مواقيت اليوم', 'Today');
  String get methodsSection => _t('طريقة الحساب والتقويم', 'Calculation & calendar');

  // ───────────── المصحف ─────────────
  String get goToPage => _t('الانتقال إلى صفحة', 'Go to page');
  String get invalidPage => _t('رقم الصفحة بين ١ و٦٠٤', 'Page number must be between 1 and 604');

  // ───────────── الأذكار: المفضلة والبحث ─────────────
  String get addToFavorites => _t('إضافة للمفضلة', 'Add to favorites');
  String get removeFromFavorites => _t('إزالة من المفضلة', 'Remove from favorites');
  String get addedToFavorites => _t('أُضيف إلى المفضلة', 'Added to favorites');
  String get removedFromFavorites => _t('أُزيل من المفضلة', 'Removed from favorites');
  String get takhrijTitle => _t('التخريج والفضل', 'Source & virtue');
  String get allChaptersTab => _t('جميع الأبواب', 'All chapters');
  String get favoritesTab => _t('المفضلة', 'Favorites');
  String get azkarSearchHint => _t('ابحث في عناوين الأبواب أو نصوص الأذكار…', 'Search chapter titles or azkar text…');
  String get chaptersResults => _t('أبواب', 'Chapters');
  String get azkarResults => _t('أذكار', 'Azkar');
  String get favChaptersTitle => _t('الأبواب المفضلة', 'Favorite chapters');
  String get favAzkarTitle => _t('الأذكار المفضلة', 'Favorite azkar');
  String get noAzkarFavorites => _t(
      'لا شيء في المفضلة بعد. اضغط ♡ بجوار أي باب أو ذكر لإضافته.',
      'Nothing here yet. Tap ♡ next to any chapter or zikr to add it.');

  // ───────────── التفسير الميسر ─────────────
  String get tafsirTitle => _t('التفسير الميسر', 'Tafsir al-Muyassar');
  String ayahLabel(int a) => _t('الآية ${n(a)}', 'Ayah $a');
  String get previousAyah => _t('الآية السابقة', 'Previous ayah');
  String get nextAyah => _t('الآية التالية', 'Next ayah');
  String sharedTafsir(int from, int to) => _t('(تفسير مشترك للآيات ${n(from)}–${n(to)})', '(shared for ayahs $from–$to)');
  String get tafsirUnavailable => _t('التفسير غير متاح لهذه الآية', 'Tafsir is not available for this ayah');
  String get copyAyahWithTafsir => _t('نسخ الآية مع تفسيرها', 'Copy ayah with tafsir');
  String get ayahTafsirCopied => _t('تم نسخ الآية وتفسيرها', 'Ayah and tafsir copied');
  String get tafsirSource => _t('المصدر: التفسير الميسر — مجمع الملك فهد لطباعة المصحف الشريف', 'Source: al-Tafsir al-Muyassar — King Fahd Glorious Quran Printing Complex');
  String get tapForTafsir => _t('اضغط على أي آية لعرض تفسيرها، واضغط مطولاً لخيارات أخرى', 'Tap any ayah for its tafsir; long-press for more options');

  // ───────────── القبلة ─────────────
  String get qiblaTitle => _t('اتجاه القبلة', 'Qibla direction');
  String get qiblaNeedsLocation => _t('حدّد موقعك أولاً لحساب اتجاه القبلة', 'Set your location first to calculate the Qibla');
  String qiblaBearing(int deg) => _t('القبلة على ${n(deg)}° من الشمال', 'Qibla is $deg° from North');
  String get qiblaAligned => _t('أنت متجه إلى القبلة ✓', 'You are facing the Qibla ✓');
  String qiblaTurn(int diff) => diff > 0
      ? _t('استدر يميناً ${n(diff)}°', 'Turn right $diff°')
      : _t('استدر يساراً ${n(-diff)}°', 'Turn left ${-diff}°');
  String get qiblaNoSensor => _t('جهازك لا يحتوي على حسّاس البوصلة (المغناطيس)، أو أنه لا يعمل.', 'Your device has no working compass (magnetometer).');
  String get webNoAdhan => _t(
      'هذه نسخة الويب: المواقيت تعمل، لكن صوت الأذان والإقامة والتذكير يحتاج تطبيق أندرويد (المتصفح لا ينبّه والتطبيق مغلق).',
      'This is the web version: prayer times work, but adhan, iqama and reminders need the Android app.');
  String get mushafFontOffline =>
      _t('يُعرض بالخط الرقمي — اتصل بالإنترنت لتحميل خط الصفحة', 'Shown in the digital font — connect to load this page');
  String get mushafDownloadTitle => _t('تحميل المصحف للقراءة دون إنترنت', 'Download the Mushaf for offline reading');
  String mushafDownloadDesc(int mb) => _t(
      'خطوط صفحات مصحف المدينة (حوالي $mb ميجا) تُحمَّل مرة واحدة ثم يعمل المصحف دون إنترنت. يُفضَّل على الواي فاي. (كل صفحة تفتحها تُحفظ تلقائياً أيضاً.)',
      'The Madinah Mushaf page fonts (about $mb MB) download once, then the Mushaf works offline. Wi-Fi recommended.');
  String get mushafDownloadButton => _t('تحميل المصحف كاملاً', 'Download the full Mushaf');
  String mushafDownloadResume(int done, int total) =>
      _t('إكمال التحميل ($done من $total)', 'Resume download ($done of $total)');
  String mushafDownloadProgress(int done, int total) => _t('تم $done من $total صفحة', '$done of $total pages');
  String get mushafDownloadFailed =>
      _t('توقف التحميل — تأكد من الاتصال بالإنترنت ثم اضغط «إكمال التحميل».', 'Download stopped — check your connection and resume.');
  String get renewTitle => _t('افتح التطبيق لتجديد مواعيد الأذان', 'Open the app to renew adhan times');
  String get renewBody =>
      _t('مواعيد الأذان مجدولة شهراً مقدماً؛ افتح التطبيق مرة ليستمر الأذان.', 'Adhan alerts are scheduled a month ahead; open the app to continue.');
  String get batteryTip => _t(
      'لضمان الأذان في وقته على بعض الأجهزة (شاومي، أوبو، هواوي، سامسونج): اسمح للتطبيق بالتشغيل التلقائي واجعل البطارية «غير مقيّدة» من إعدادات التطبيق.',
      'On some phones (Xiaomi, Oppo, Huawei, Samsung), allow autostart and set battery to “Unrestricted” for on-time adhan.');
  String get searchCountryOrCity => _t('ابحث عن دولة أو مدينة…', 'Search a country or city…');
  String locationSavedPlace(String place) => _t('تم حفظ الموقع: $place', 'Location saved: $place');
  String get mushafBackground => _t('خلفية المصحف', 'Mushaf background');
  String get mushafBgCream => _t('كريمي (سمني)', 'Cream');
  String get mushafBgWhite => _t('أبيض', 'White');
  String get mushafBgNight => _t('ليلي', 'Night');
  String get adhanHealthTitle => _t('حالة الأذان على هذا الجهاز', 'Adhan status on this phone');
  String get healthNotifications => _t('الإشعارات مسموحة', 'Notifications allowed');
  String get healthExact => _t('المنبّه في الوقت بالضبط', 'Exact alarms allowed');
  String get healthBattery => _t('البطارية «غير مقيّدة» للتطبيق', 'Battery unrestricted for the app');
  String get healthAutostart =>
      _t('التشغيل التلقائي (شاومي، أوبو، فيفو، هواوي، إنفنكس…)', 'Autostart (Xiaomi, Oppo, Vivo, Huawei, Infinix…)');
  String get healthAllow => _t('السماح', 'Allow');
  String get healthOpen => _t('فتح', 'Open');
  String get healthRetry => _t('إعادة', 'Retry');
  String healthScheduled(int n, String next) => _t('مجدول $n تنبيهاً — القادم: $next', '$n alerts scheduled — next: $next');
  String get healthNotScheduled => _t('لم تُجدول التنبيهات بعد', 'Alerts not scheduled yet');
  String healthScheduleFailed(int n) =>
      _t('تعذّرت جدولة $n تنبيه — اضغط «إعادة»', 'Could not schedule $n alerts — tap Retry');
  String get testInOneMinute => _t('تجربة الأذان بعد دقيقة', 'Test the adhan in one minute');
  String testScheduledAt(String time) => _t('التجربة مجدولة الساعة $time', 'Test scheduled at $time');
  String get testInOneMinuteHint => _t(
      'اقفل التطبيق والشاشة الآن وانتظر دقيقة. إن لم يصل الأذان: فعّل «السماح» للبطارية و«التشغيل التلقائي».',
      'Close the app and lock the screen now. If nothing comes, allow battery and autostart.');
  String get adhanTestScheduledBody =>
      _t('هذه تجربة: إن وصلك هذا الإشعار فالأذان يعمل على جهازك ✓', 'Test: if you see this, the adhan works on your phone ✓');
  String get batteryPromptTitle => _t('حتى يعمل الأذان في وقته', 'So the adhan arrives on time');
  String get batteryPromptBody => _t(
      'بعض الهواتف توقف تنبيهات التطبيقات لتوفير البطارية. اسمح للتطبيق بالعمل في الخلفية، وفعّل «التشغيل التلقائي» إن وُجد في جهازك.',
      'Some phones stop app alarms to save battery. Allow the app to run in the background and enable autostart if your phone has it.');
  String get later => _t('لاحقاً', 'Later');
  String healthAlarmVolume(int v) =>
      _t('صوت المنبّه (يُشغَّل عليه الأذان): $v٪', 'Alarm volume (used by the adhan): $v%');
  String get healthRaise => _t('رفعه', 'Raise');
  String get updateTitle => _t('يوجد تحديث جديد للتطبيق', 'A new update is available');
  String get updateBody => _t(
      'نزل إصدار أحدث من «الدُّرَر الفريدة» فيه تحسينات وإصلاحات. اضغط «تحديث الآن» لتنزيله، ثم افتح الملف واضغط «تحديث» — بياناتك وإعداداتك تبقى كما هي.',
      'A newer version is out with improvements and fixes. Tap “Update now”, open the file and tap “Update” — your data and settings stay.');
  String get updateNow => _t('تحديث الآن', 'Update now');
  String get namesTapHint =>
      _t('اضغط على الاسم لمعرفة معناه (أو قف عليه بالمؤشر / اضغط مطوّلاً للمحة سريعة)', 'Tap a name to see its meaning');
  String get namesMeaningsLabel => _t('المعاني', 'Meanings');
  String get namesMeaningsShortSource =>
      _t('المصدر: «شأن الدعاء» للإمام الخطابي (ت 388هـ)', 'Source: Sha’n al-Du‘a’ by al-Khattabi (d. 388 AH)');
  String get previous => _t('السابق', 'Previous');
  String get next => _t('التالي', 'Next');
  String get dhikrNotifTitle => _t('ذكر الله 🤍', 'Remember Allah 🤍');
  String get dhikrChannel => _t('الذكر الدوري', 'Periodic dhikr');
  String get dhikrChannelDesc => _t('تذكير بذكر الله على فترات خلال اليوم', 'Dhikr reminders through the day');
  String get dhikrSetting => _t('تذكير بالذكر على مدار اليوم', 'Dhikr reminders through the day');
  String get dhikrSettingDesc => _t(
      'تسبيح وتهليل واستغفار وصلاة على النبي ﷺ، تتناوب على فترات منتظمة.',
      'Tasbih, tahlil, istighfar and salawat, rotating at regular intervals.');
  String dhikrEvery(int m) => m == 60 ? _t('كل ساعة', 'Every hour') : _t('كل $m دقيقة', 'Every $m min');
  String get dhikrFromLabel => _t('من الساعة', 'From');
  String get dhikrToLabel => _t('إلى الساعة', 'To');
  String get qiblaStart => _t('تشغيل البوصلة', 'Start the compass');
  String get qiblaTips => _t(
      '• ضع الهاتف مستوياً بعيداً عن المعادن والأجهزة الكهربائية.\n'
      '• إن بدت البوصلة غير دقيقة فحرّك الهاتف في الهواء على شكل الرقم 8 لمعايرتها.\n'
      '• الاتجاه محسوب من الشمال الحقيقي، وقد تختلف البوصلة المغناطيسية بضع درجات حسب موقعك.',
      '• Hold the phone flat, away from metal and electronics.\n'
      '• If the compass seems off, move the phone in a figure-8 to calibrate it.\n'
      '• The bearing is from true North; a magnetic compass may differ by a few degrees depending on where you are.');

  // ───────────── الأدعية والأسماء والمناسك ─────────────
  String get copied => _t('تم النسخ', 'Copied');
  String get duasTitle => _t('الأدعية', 'Supplications');
  String get quranicDuas => _t('أدعية من القرآن', 'From the Quran');
  String get propheticDuas => _t('أدعية نبوية', 'Prophetic');
  String get propheticDuasNote => _t(
      'الأدعية النبوية من كتاب «حصن المسلم» بنصها وتخريجها.',
      'Prophetic supplications are from Hisn al-Muslim, with their sources.');
  String get namesTitle => _t('أسماء الله الحسنى', 'Names of Allah');
  String get sourceLabel => _t('المصدر', 'Source');
  String get hajjTitle => _t('مناسك الحج والعمرة', 'Hajj & Umrah');
  String get referencesLabel => _t('المراجع', 'References');

  // ───────────── المؤذن والإقامة ─────────────
  String get muezzinTitle => _t('أذان الظهر والعصر والمغرب والعشاء', 'Adhan for Dhuhr, Asr, Maghrib and Isha');
  String get fajrMuezzinTitle => _t('أذان الفجر', 'Fajr adhan');
  String muezzinName(String key) => switch (key) {
        'adhan_makkah' => _t('المسجد الحرام — مكة المكرمة', 'Masjid al-Haram — Makkah'),
        'adhan_dosari' => _t('الشيخ ياسر الدوسري — مكة المكرمة', 'Sheikh Yasser al-Dosari — Makkah'),
        'adhan_madinah' => _t('المسجد النبوي — المدينة المنورة', 'Masjid an-Nabawi — Madinah'),
        'adhan_quds' => _t('أذان القدس', 'Al-Quds adhan'),
        'adhan_cairo' => _t('الشيخ نصر الدين طوبار — القاهرة', 'Sheikh Nasr al-Din Tobar — Cairo'),
        'adhan_refaat' => _t('الشيخ محمد رفعت', 'Sheikh Muhammad Refaat'),
        'adhan_abdulbasit' => _t('الشيخ عبد الباسط عبد الصمد (١)', 'Sheikh Abdul Basit Abdus Samad (1)'),
        'adhan_abdulbasit2' => _t('الشيخ عبد الباسط عبد الصمد (٢)', 'Sheikh Abdul Basit Abdus Samad (2)'),
        'adhan_minshawi' => _t('الشيخ المنشاوي', 'Sheikh al-Minshawi'),
        'adhan_mustafa' => _t('الشيخ مصطفى إسماعيل', 'Sheikh Mustafa Ismail'),
        'adhan_husary' => _t('الشيخ محمود خليل الحصري', 'Sheikh Mahmoud Khalil al-Husary'),
        'adhan_banna' => _t('الشيخ محمود علي البنا', 'Sheikh Mahmoud Ali al-Banna'),
        'fajr_makkah' => _t('المسجد الحرام — مكة المكرمة', 'Masjid al-Haram — Makkah'),
        'fajr_madinah' => _t('المسجد النبوي — المدينة المنورة', 'Masjid an-Nabawi — Madinah'),
        'fajr_egypt' => _t('أذان الفجر — مصر', 'Fajr adhan — Egypt'),
        'fajr_tobar' => _t('الشيخ نصر الدين طوبار', 'Sheikh Nasr al-Din Tobar'),
        'fajr_alafasy' => _t('الشيخ مشاري راشد العفاسي', 'Sheikh Mishary Rashid Alafasy'),
        'fajr_dosari' => _t('الشيخ ياسر الدوسري', 'Sheikh Yasser al-Dosari'),
        'fajr_majlad' => _t('أحمد نواف المجلاد', 'Ahmad Nawaf al-Majlad'),
        'iqama' => _t('الإقامة — الشيخ مشاري راشد العفاسي', 'Iqama — Sheikh Mishary Rashid Alafasy'),
        _ => _t('الأذان', 'Adhan'),
      };
  String soundChannelName(String key) => key.startsWith('fajr_')
      ? '${_t('أذان الفجر', 'Fajr adhan')}: ${muezzinName(key)}'
      : key == 'iqama'
          ? iqamaChannel
          : '${_t('الأذان', 'Adhan')}: ${muezzinName(key)}';
  String get muezzinMissing => _t(
      'لم يُضف ملف هذا الأذان في هذه النسخة بعد — سيُستعمل صوت آخر متاح أو صوت النظام',
      'This recording is not in this build yet — another available sound or the system sound is used');
  String get chooseMuezzin => _t('اختر المؤذن — اضغط ▶ للتجربة', 'Choose the muezzin — tap ▶ to preview');
  String get stopPreview => _t('إيقاف التجربة', 'Stop preview');
  String get jumuah => _t('الجمعة', 'Jumu‘ah');

  String get iqamaSetting => _t('تنبيه الإقامة', 'Iqama alert');
  String get iqamaSubtitle =>
      _t('بعد الأذان بالمدة المحددة لكل صلاة (اضغط على الصلاة لتعديلها)', 'After the adhan by the set minutes (tap a prayer to change)');
  String get iqamaChannel => _t('الإقامة', 'Iqama');
  String iqamaTitle(String prayer) => _t('حان وقت إقامة صلاة $prayer', 'Iqama for $prayer prayer');
  String get iqamaBody => _t('أقيموا الصلاة', 'Establish the prayer');
  String iqamaMinutes(int n) => _t('$n د', '$n min');
  String iqamaAfter(String prayer) => _t('الإقامة بعد أذان $prayer بـ', 'Iqama after $prayer adhan by');
  String minutesLabel(int n) => _t('$n دقيقة', '$n minutes');
  String get iqamaTest => _t('تجربة صوت الإقامة', 'Test the iqama sound');

  String get afterAzkarSetting => _t('تذكير أذكار ما بعد الصلاة', 'After-prayer azkar reminder');
  String get afterAzkarSubtitle =>
      _t('بعد الإقامة بعشر دقائق — اضغط الإشعار لقراءة الأذكار', '10 minutes after the iqama — tap to read the azkar');
  String get afterAzkarChannel => _t('أذكار بعد الصلاة', 'After-prayer azkar');
  String afterAzkarTitle(String prayer) => _t('أذكار بعد صلاة $prayer', 'Azkar after $prayer prayer');
  String get afterAzkarBody => _t('اضغط لقراءة الأذكار بعد السلام من الصلاة', 'Tap to read the azkar after the prayer');
  String get alertsEnabledOnce =>
      _t('تم تفعيل تنبيهات الأذان والإقامة والأذكار', 'Adhan, iqama and azkar alerts are on');
  String get alertsNeedLocation =>
      _t('تم تفعيل التنبيهات — حدّد موقعك ليعمل الأذان', 'Alerts are on — set your location for the adhan');
  String get setLocation => _t('تحديد الموقع', 'Set location');
}
