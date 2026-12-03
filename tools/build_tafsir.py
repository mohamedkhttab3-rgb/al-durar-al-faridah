#!/usr/bin/env python3
"""
يبني assets/data/tafsir_muyassar.json: التفسير الميسر (مجمع الملك فهد لطباعة المصحف الشريف)
مربوطاً برقم السورة ورقم الآية، للعمل دون إنترنت.

المصدر الأساسي: نسخة Tanzil (ar.muyassar) عبر https://github.com/Kristories/quran
   fixtures/ar/muyassar/source.json
مصدر المقارنة: https://github.com/spa5k/tafsir_api  tafsir/ar-tafsir-muyassar/<surah>.json

الاستخدام:
  python3 tools/build_tafsir.py assets/data/quran.json kristories_source.json spa5k_dir assets/data/tafsir_muyassar.json

يتحقق من: 114 سورة، وعدد آيات كل سورة = quran.json، ولا تفسير فارغ،
ويقارن كل آية بالمصدر الثاني (بعد حذف التشكيل والأقواس) ويطبع نسبة التطابق.
"""
import json, re, sys, difflib

def fail(m):
    print('خطأ:', m, file=sys.stderr); sys.exit(1)

TASHKEEL = re.compile('[ؐ-ًؚ-ٰٟۖ-ۭ]')
def norm(t):
    t = TASHKEEL.sub('', t)
    t = re.sub(r'[()\[\]﴿﴾«»"،,.؛:\-–—]', ' ', t)
    t = re.sub('[أإآٱ]', 'ا', t).replace('ى', 'ي').replace('ة', 'ه')
    return ' '.join(t.split())

def main():
    if len(sys.argv) != 5: fail(__doc__)
    quran, src, spa, out = sys.argv[1:]
    q = json.load(open(quran, encoding='utf-8'))
    counts = {s['n']: len(s['ayahs']) for s in q['surahs']}
    data = json.load(open(src, encoding='utf-8'))
    if len(data) != 114: fail('عدد السور ليس 114')
    result = []
    total = 0; low = []
    for s in data:
        n = s['number']; verses = s['verses']
        if len(verses) != counts[n]: fail(f'سورة {n}: {len(verses)} مقابل {counts[n]}')
        texts = []
        other = {x['ayah']: x['text'] for x in json.load(open(f'{spa}/{n}.json', encoding='utf-8'))}
        for i, v in enumerate(verses, 1):
            if v['number'] != i: fail(f'ترتيب غير صحيح {n}:{i}')
            t = (v['translation'] or '').strip()
            if not t: fail(f'تفسير فارغ {n}:{i}')
            texts.append(t)
            o = other.get(i, '')
            r = difflib.SequenceMatcher(None, norm(t), norm(o), autojunk=False).ratio() if o else 0
            if r < 0.85: low.append((n, i, round(r, 2)))
            total += 1
        result.append(texts)
    if total != 6236: fail(f'المجموع {total}')
    json.dump({'source': 'التفسير الميسر — مجمع الملك فهد لطباعة المصحف الشريف (نسخة Tanzil ar.muyassar)',
               'surahs': result}, open(out, 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
    print(f'تم: {total} آية → {out}')
    print(f'آيات يختلف فيها المصدر الثاني بوضوح (تطابق < 85%): {len(low)}', low[:25])

main()
