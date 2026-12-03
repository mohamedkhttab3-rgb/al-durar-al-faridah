#!/usr/bin/env python3
"""
يبني assets/data/mushaf_v2.json: صفحات مصحف المدينة (طبعة 1421هـ، 604 صفحات × 15 سطراً) بخطوط
مجمع الملك فهد الخاصة بكل صفحة (QCF V2)، فتُرسم كل كلمة بالرسم نفسه الموجود في المصحف المطبوع.

المصادر:
  • تخطيط الأسطر ورموز الكلمات (qpcV2) لكل صفحة: https://github.com/zonetecde/mushaf-layout  mushaf/QPC2
  • ملف المقارنة لرموز كل آية: https://github.com/nuqayah/qpc-fonts  mushaf-v2.txt
  • خطوط الصفحات (QCF2001…QCF2604.ttf): https://github.com/nuqayah/qpc-fonts  mushaf-v2/
    (تُنزَّل أثناء البناء في GitHub Actions دون أي تعديل — انظر build.yml)

التلوين بالأحمر («مصحف لفظ الجلالة وأسماء الله الحسنى»):
  • لفظ الجلالة وصيغه (الله، لله، بالله، اللهم…)،
  • اسما «الرحمن» و«الرحيم» (المعرّف) — وكلاهما في القرآن لا يُطلق معرّفاً إلا على الله تعالى،
  • لفظ «الرب» ومشتقاته (رب، ربنا، ربكم، ربهم، ربي…)، ما عدا مواضع لا يُراد بها الله تعالى
    بحسب التفسير الميسر (EXCLUDE_RABB).
  أما بقية الأسماء (العزيز، الملك، العظيم، الكريم…) فتأتي في القرآن وصفاً لغير الله أيضاً،
  فلا تُلوَّن آلياً تجنباً للخطأ.

الاستخدام:
  python3 tools/build_mushaf_v2.py assets/data/quran.json mushaf-layout/mushaf/QPC2 qpc-fonts/mushaf-v2.txt \
      assets/data/mushaf_v2.json [qpc-fonts/mushaf-v2  (اختياري: للتحقق من وجود كل رمز في خط صفحته)]
"""
import json, re, sys

TASH = re.compile('[ؐ-ًؚ-ٰٟۖ-ۭـ]')


def skel(w):
    """هيكل الكلمة: بلا تشكيل ولا علامات ولا أرقام، مع توحيد الألف."""
    w = re.sub('[٠-٩0-9]', '', w)
    w = TASH.sub('', w).replace('ٱ', 'ا')
    w = re.sub('[أإآ]', 'ا', w).replace('ى', 'ي')
    return re.sub(r'[^ء-ي]', '', w)


PREFIX = '(?:و|ف|ب|ل|ك|ا|وب|فب|ول|فل|وك|اف|افب|اب|ال)?'
# «تالله» (قسم) و«ءآلله» (استفهام) خاصة بلفظ الجلالة
JALALAH = re.compile('^(?:' + PREFIX[3:-2] + '|ت|وت|ء)?(?:الله|لله|اللهم)$')
RAHMAN = re.compile('^' + PREFIX + '(?:الرحمن|للرحمن)$')
RAHIM = re.compile('^(?:و|ف)?الرحيم$')
# سوابق «رب»: لا تُقبل «ك» ولا «أ» وحدها حتى لا تُلوَّن «كَرْب» (الضيق) و«أَرْبَى» (أكثر عدداً)؛ «أل» = استفهام + لام («ألربك»)
RABB_PREFIX = '(?:و|ف|ب|ل|وب|فب|ول|فل|فو|ال)?'
RABB = re.compile('^' + RABB_PREFIX + '(?:رب|ربك|ربكم|ربكما|ربنا|ربه|ربها|ربهم|ربهما|ربهن|ربي)$')

# مواضع «رب» التي لا يُراد بها الله تعالى (سورة، آية، هيكل الكلمة، ترتيب ورودها في الآية بين المطابقات)
#  12:23 «إنه ربي أحسن مثواي» = سيدي (العزيز)     12:41 «فيسقي ربه خمراً» = سيده (الملك)
#  12:42 «اذكرني عند ربك… ذكر ربه» = سيده        12:50 «ارجع إلى ربك» = سيدك (الأولى فقط)
#  6:76–78 «هذا ربي» في محاجّة إبراهيم قومه عن الكوكب والقمر والشمس
#  79:24 «أنا ربكم الأعلى» من قول فرعون
EXCLUDE_RABB = {
    (12, 23, 'ربي', 1), (12, 41, 'ربه', 1), (12, 42, 'ربك', 1), (12, 42, 'ربه', 1), (12, 50, 'ربك', 1),
    (6, 76, 'ربي', 1), (6, 77, 'ربي', 1), (6, 78, 'ربي', 1), (79, 24, 'ربكم', 1),
}


def red_kind(s):
    if JALALAH.match(s):
        return 'jalalah'
    if RAHMAN.match(s) or RAHIM.match(s):
        return 'name'
    if RABB.match(s):
        return 'rabb'
    return None


def fail(m):
    print('خطأ:', m, file=sys.stderr); sys.exit(1)


def main():
    if len(sys.argv) not in (5, 6): fail(__doc__)
    quran_p, layout_dir, v2txt, out_p = sys.argv[1:5]
    fonts_dir = sys.argv[5] if len(sys.argv) == 6 else None
    quran = json.load(open(quran_p, encoding='utf-8'))
    keys = [(s['n'], a['n']) for s in quran['surahs'] for a in s['ayahs']]
    ref = [l.rstrip('\n').split(',', 1)[1].replace(' ', '') for l in open(v2txt, encoding='utf-8')]
    if len(ref) != 6236: fail('mushaf-v2.txt ليس 6236 سطراً')
    ref_codes = dict(zip(keys, ref))

    pages = []
    codes = {}
    rabb_seen = {}
    reds = {'jalalah': 0, 'name': 0, 'rabb': 0}
    excluded = 0
    headers = []
    first_page = {}
    for p in range(1, 605):
        d = json.load(open(f'{layout_dir}/page-{p:03d}.json', encoding='utf-8'))
        if d['page'] != p: fail(f'رقم صفحة {p}')
        lines = []
        for ln in d['lines']:
            t = ln['type']
            if t == 'surah-header':
                s = int(ln['surah']); lines.append(['H', s]); headers.append(s)
            elif t == 'basmala':
                lines.append(['B'])
            elif t == 'text':
                items = []
                for w in ln['words']:
                    s, a, i = map(int, w['location'].split(':'))
                    code = w['qpcV2']
                    first_page.setdefault((s, a), p)
                    codes[(s, a)] = codes.get((s, a), '') + code.replace(' ', '')
                    sk = skel(w['word'])
                    kind = red_kind(sk) if sk else None
                    if kind == 'rabb':
                        n = rabb_seen.get((s, a, sk), 0) + 1
                        rabb_seen[(s, a, sk)] = n
                        if (s, a, sk, n) in EXCLUDE_RABB:
                            kind = None; excluded += 1
                    if kind: reds[kind] += 1
                    items.append([code, s, a, 1 if kind else 0])
                lines.append(items)
            else:
                fail(f'نوع سطر غير معروف {t}')
        expected = 8 if p in (1, 2) else 15
        if len(lines) != expected: fail(f'صفحة {p}: {len(lines)} سطراً')
        pages.append(lines)

    # تحقق: رموز كل آية = ملف المقارنة (ملف المقارنة يُسقط أحياناً رمز رقم الآية الأخير فقط)، وكل الآيات موجودة
    missing_marker = 0
    no_ref = 0
    for k in keys:
        c, r = codes.get(k, ''), ref_codes[k]
        if not c: fail(f'الآية {k} غير موجودة في التخطيط')
        if r == 'None':  # ملف المقارنة خالٍ لبعض فواتح السور (الحروف المقطعة)
            no_ref += 1; continue
        if c == r: continue
        if c[:-1] == r: missing_marker += 1; continue
        fail(f'رموز الآية {k} لا تطابق mushaf-v2.txt')
    print('آيات يُسقط ملف المقارنة رمز رقمها:', missing_marker, '— آيات بلا رموز في ملف المقارنة:', no_ref)
    if no_ref > 25: fail('عدد كبير من الآيات بلا مقارنة')
    if headers != list(range(1, 115)): fail('عناوين السور')
    if excluded != len(EXCLUDE_RABB): fail(f'استثناءات «رب» المطبّقة {excluded} من {len(EXCLUDE_RABB)}')

    if fonts_dir:
        from fontTools.ttLib import TTFont
        for p, lines in enumerate(pages, 1):
            cmap = TTFont(f'{fonts_dir}/QCF2{p:03d}.ttf', lazy=True).getBestCmap()
            for ln in lines:
                if ln and isinstance(ln[0], list):
                    for code, *_ in ln:
                        for ch in code.replace(' ', ''):
                            if ord(ch) not in cmap: fail(f'الرمز {hex(ord(ch))} غير موجود في خط الصفحة {p}')

    out = {
        'source': 'مصحف المدينة النبوية (مجمع الملك فهد، خطوط QCF V2 — طبعة 1421هـ)؛ '
                  'التخطيط من zonetecde/mushaf-layout ومُقارَن بـ nuqayah/qpc-fonts',
        'basmala': ' '.join(pages[0][1][i][0] for i in range(3)) + ' ' + pages[0][1][3][0].split(' ')[0],  # بسملة الفاتحة بخط الصفحة الأولى (دون رقم الآية)
        'pages': pages,
        'ayahPage': [[s, a, first_page[(s, a)]] for (s, a) in keys if a == 1],
    }
    # صفحة بداية كل آية (مضغوطة: لكل سورة قائمة صفحات آياتها)
    out['ayahPages'] = [[first_page[(s, a)] for (s2, a) in keys if s2 == s] for s in range(1, 115)]
    del out['ayahPage']
    json.dump(out, open(out_p, 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
    print(f'تم: 604 صفحة؛ ملوّن بالأحمر: الجلالة {reds["jalalah"]}، الرحمن/الرحيم {reds["name"]}، '
          f'الرب {reds["rabb"]} (مستثنى {excluded}) → {out_p}')


main()
