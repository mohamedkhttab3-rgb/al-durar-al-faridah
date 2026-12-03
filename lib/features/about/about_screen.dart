import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/widgets/ornaments.dart';
import '../azkar/data/azkar_repository.dart';
import '../hadith/data/hadith_repository.dart';
import '../quran/data/quran_repository.dart';

/// عن تطبيق الدرر الفريدة: نبذة، مصادر البيانات الشرعية، الخصوصية، وعبارة الإهداء.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final quran = context.watch<QuranRepository>();
    final azkar = context.watch<AzkarRepository>();
    final hadith = context.watch<HadithRepository>();
    final s = S.of(context);
    final ar = s.isAr;
    final theme = Theme.of(context);
    final azkarCount = azkar.categories.fold<int>(0, (sum, c) => sum + c.items.length);
    String t(String a, String e) => ar ? a : e;

    return Scaffold(
      appBar: AppBar(title: Text(s.aboutApp)),
      body: ReadableWidth(
        maxWidth: 680,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Image.asset('assets/images/app_icon_small.png', width: 96, height: 96),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'الدُّرَر الفريدة',
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: TextStyle(fontFamily: AppFonts.reading, fontSize: 32, fontWeight: FontWeight.w700),
            ),
            if (!ar)
              Text('Al-Durar Al-Faridah', textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
            Text(
              t('الإصدار ${s.n(AppInfo.version)} • يعمل بالكامل دون إنترنت',
                  'Version ${AppInfo.version} • Works fully offline'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
            SectionTitle(t('نبذة عن التطبيق', 'About the app')),
            _Card(
              icon: Icons.auto_stories_rounded,
              title: s.appName,
              lines: [
                t(
                  'تطبيق إسلامي يجمع المصحف الشريف كاملاً، وأذكار اليوم والليلة من «حصن المسلم»، وألف حديث مما رواه البخاري ومسلم، بواجهة هادئة مريحة للعين، ويعمل بالكامل دون اتصال بالإنترنت ودون إعلانات.',
                  'An Islamic app that brings together the complete Holy Quran, the daily azkar from Hisn al-Muslim, and one thousand hadith narrated by al-Bukhari and Muslim — in a calm, eye-friendly design that works fully offline, with no ads.',
                ),
              ],
            ),
            SectionTitle(t('مصادر البيانات الشرعية', 'Sources')),
            _Card(
              icon: Icons.menu_book_rounded,
              title: t('القرآن الكريم', 'The Holy Quran'),
              lines: [
                t('النص: مجمع الملك فهد لطباعة المصحف الشريف — مصحف المدينة النبوية، رواية حفص عن عاصم (ملف البيانات hafsData الإصدار ١٨).',
                    'Text: King Fahd Glorious Quran Printing Complex — Madinah Mushaf, Hafs from Asim (hafsData, version 18).'),
                t('الخط: خط حفص العثماني الرقمي من مجمع الملك فهد، المطابق لنص البيانات.',
                    'Font: the KFGQPC Uthmanic Hafs font, matching the text data.'),
                t('نوع السور (مكية/مدنية): البيانات الوصفية لمشروع تنزيل (Tanzil).',
                    'Meccan/Medinan classification: Tanzil project metadata.'),
                if (quran.surahs.isNotEmpty)
                  t('المحتوى: ${s.n(quran.surahs.length)} سورة، ${s.n(quran.totalAyahs)} آية.',
                      'Content: ${quran.surahs.length} surahs, ${quran.totalAyahs} verses.'),
                t('نص الآيات معروض كما ورد في ملف المجمع دون أي تعديل.',
                    'The verses are shown exactly as published by the Complex, unmodified.'),
              ],
            ),
            _Card(
              icon: Icons.wb_twilight_rounded,
              title: s.azkar,
              lines: [
                t('كتاب «حصن المسلم من أذكار الكتاب والسنة» للشيخ سعيد بن علي بن وهف القحطاني.',
                    '“Hisn al-Muslim” (Fortress of the Muslim) by Sheikh Sa‘id ibn Ali ibn Wahf al-Qahtani.'),
                t('البيانات المنظّمة مع عدد مرات التكرار والترجمة الإنجليزية: مشروع Islamic-Pro-azkar-API (رخصة MIT).',
                    'Structured data with repetition counts and English translation: Islamic-Pro-azkar-API (MIT licence).'),
                if (azkar.categories.isNotEmpty)
                  t('المحتوى: ${s.n(azkar.categories.length)} باباً، ${s.n(azkarCount)} ذكراً.',
                      'Content: ${azkar.categories.length} chapters, $azkarCount supplications.'),
              ],
            ),
            _Card(
              icon: Icons.format_quote_rounded,
              title: s.hadith,
              lines: [
                t('مختارة من كتاب «رياض الصالحين» للإمام يحيى بن شرف النووي.',
                    'Selected from “Riyad as-Salihin” by Imam Yahya ibn Sharaf an-Nawawi.'),
                t('اقتصر الاختيار على ما خرّجه الإمام البخاري أو الإمام مسلم أو كلاهما (متفق عليه) حسب تخريج الكتاب.',
                    'Only hadith that the book attributes to al-Bukhari, Muslim, or both (agreed upon) were selected.'),
                t('النص العربي والترجمة الإنجليزية من موقع Sunnah.com، ورقم كل حديث هو رقمه في رياض الصالحين.',
                    'Arabic text and English translation from Sunnah.com; each number is the hadith’s number in Riyad as-Salihin.'),
                if (hadith.hadiths.isNotEmpty)
                  t('المحتوى: ${s.n(hadith.hadiths.length)} حديث.', 'Content: ${hadith.hadiths.length} hadith.'),
              ],
            ),
            _Card(
              icon: Icons.font_download_outlined,
              title: t('الخطوط', 'Fonts'),
              lines: [
                t('خط «أميري» للأذكار والأحاديث، وخط «القاهرة» للواجهة — كلاهما برخصة SIL Open Font License.',
                    'Amiri for azkar and hadith, Cairo for the interface — both under the SIL Open Font License.'),
              ],
            ),
            SectionTitle(t('سياسة الخصوصية', 'Privacy policy')),
            _Card(
              icon: Icons.privacy_tip_outlined,
              title: t('خصوصيتك محفوظة', 'Your privacy is protected'),
              lines: [
                t('لا يجمع التطبيق أي بيانات شخصية، ولا يحتاج إلى حساب أو تسجيل دخول.',
                    'The app collects no personal data and needs no account or sign-in.'),
                t('لا يتصل التطبيق بالإنترنت ولا يحتوي على إعلانات أو أدوات تتبّع.',
                    'The app does not connect to the internet and has no ads or trackers.'),
                t('الإذن الوحيد الذي قد يُطلب هو إذن الإشعارات، وفقط عند تفعيلك تذكير الأذكار.',
                    'The only permission it may ask for is notifications — and only when you turn on azkar reminders.'),
                t('العلامات المرجعية والمفضلة وتقدّم الأذكار تُحفظ على جهازك فقط وتُحذف بحذف التطبيق.',
                    'Bookmarks, favorites and azkar progress are stored only on your device and are removed with the app.'),
              ],
            ),
            if (AppInfo.contactEmail.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                t('للإبلاغ عن أي خطأ:', 'To report any error:'),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
              SelectableText(
                AppInfo.contactEmail,
                textAlign: TextAlign.center,
                style: TextStyle(color: theme.colorScheme.primary),
              ),
            ],
            const SizedBox(height: 24),
            const _Dedication(),
          ],
        ),
      ),
    );
  }
}

/// عبارة الإهداء في أسفل الصفحة.
class _Dedication extends StatelessWidget {
  const _Dedication();

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = dark ? AppColors.goldSoft : AppColors.emeraldDeep;
    return OrnateFrame(
      fill: dark ? const Color(0xFF13201C) : const Color(0xFFF3EAD3),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      child: Column(
        children: [
          Text(
            'صدقة جارية عن',
            textDirection: TextDirection.rtl,
            style: TextStyle(fontFamily: AppFonts.reading, fontSize: 18, color: ink),
          ),
          const SizedBox(height: 4),
          const Text(
            'فريدة محمد خطاب',
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontFamily: AppFonts.reading,
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: AppColors.gold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'نسألكم الدعاء',
            textDirection: TextDirection.rtl,
            style: TextStyle(fontFamily: AppFonts.reading, fontSize: 17, color: ink),
          ),
          if (!s.isAr) ...[
            const SizedBox(height: 10),
            Text(
              'An ongoing charity (Sadaqah Jariyah) for Farida Mohamed Khattab — please remember her in your prayers.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, height: 1.6, color: ink),
            ),
          ],
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.icon, required this.title, required this.lines});

  final IconData icon;
  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.gold),
              const SizedBox(width: 8),
              Expanded(
                child: Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 9),
                    child: Icon(Icons.circle, size: 6, color: AppColors.gold),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(line, style: const TextStyle(height: 1.7))),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
