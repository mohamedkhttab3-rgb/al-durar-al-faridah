#!/usr/bin/env python3
"""
يضيف «التخريج والفضل» (حاشية كتاب حصن المسلم) إلى كل ذكر في assets/data/azkar.json.

المصدر: https://github.com/rn0x/hisn_almuslim_json  (hisn_almuslim.json: لكل باب "text" و"footnote")

الطريقة (محافظة: لا يُضاف تخريج إلا عند اليقين من موضعه):
  1. في كل باب تُستبعد الحواشي اللغوية/السياقية، وتُبقى حواشي المصادر (فيها اسم مصدر: البخاري، مسلم،…).
  2. إذا تساوى عدد حواشي المصادر مع عدد نصوص الباب رُبطت بالترتيب.
     (لبابَي أذكار الصباح والمساء وأذكار النوم ربط يدوي مُراجَع في MANUAL.)
  3. يُطابَق كل ذكر في azkar.json مع نص الباب المقابل بالتشابه (بعد حذف التشكيل)،
     ويُقبل فقط إذا كان التشابه ≥ 0.6 وأعلى بوضوح من ثاني أقرب نص.
الاستخدام:  python3 tools/add_azkar_takhrij.py path/to/hisn_almuslim.json assets/data/azkar.json
"""
import json, re, sys, difflib

SRC = re.compile(r'البخاري|مسلم\s*\d|مسلم|أبو داود|ابو داود|الترمذي|النسائي|ابن ماجه|أحمد|الحاكم|ابن السني|الطبراني|'
                 r'مالك|البيهقي|ابن حبان|الدارمي|صحيح|سورة|ابن أبي شيبة|عبد الرزاق|الألباني|أخرجه|رواه|متفق عليه')
TASH = re.compile('[ؐ-ًؚ-ٰٟۖ-ۭ]')

def norm(t):
    t = TASH.sub('', t); t = re.sub('[أإآٱ]', 'ا', t).replace('ى', 'ي').replace('ة', 'ه')
    t = re.sub(r'[^ء-ي ]', ' ', t); return ' '.join(t.split())

def sim(a, b): return difflib.SequenceMatcher(None, norm(a), norm(b), autojunk=False).ratio()

# ربط يدوي (فهرس النص ← فهارس الحواشي) بعد مراجعة كل حاشية مقابل نصها.
MANUAL = {
    'أذكار الصباح والمساء': {1: [1], 2: [2], 3: [5], 4: [7], 5: [9], 6: [11], 7: [13], 8: [14], 9: [15], 10: [16],
                             11: [17], 12: [18], 13: [19], 14: [20], 15: [23], 16: [25], 17: [26], 18: [27, 28],
                             19: [29], 20: [30], 21: [31], 22: [32], 23: [33], 24: [34]},
    'أذكار النوم': {0: [0], 1: [1], 2: [2], 3: [4], 4: [5], 5: [7], 6: [8], 7: [9], 8: [10], 9: [11], 10: [12],
                    11: [13], 12: [15]},
}

def clean_ref(t):
    t = ' '.join(t.replace('\n', ' ').split())
    return t.strip(' .،')

def main():
    hisn = json.load(open(sys.argv[1], encoding='utf-8'))
    path = sys.argv[2]
    data = json.load(open(path, encoding='utf-8'))
    chapters = {norm(k): (k, v) for k, v in hisn.items()}
    added = 0; total = 0; skipped_ch = []
    for cat in data['categories']:
        total += len(cat['items'])
        for it in cat['items']:
            it.pop('reference', None)
        key = norm(cat['title'])
        best = max(chapters, key=lambda k: difflib.SequenceMatcher(None, key, k).ratio())
        if difflib.SequenceMatcher(None, key, best).ratio() < 0.85:
            skipped_ch.append(cat['title']); continue
        name, ch = chapters[best]
        texts = ch['text']; notes = ch['footnote']
        if name in MANUAL:
            refs = {ti: ' — '.join(clean_ref(notes[f]) for f in fs) for ti, fs in MANUAL[name].items()}
        else:
            src = [clean_ref(f) for f in notes if not f.strip().startswith('*') and SRC.search(f)]
            if len(src) != len(texts):
                skipped_ch.append(cat['title']); continue
            refs = dict(enumerate(src))
        for it in cat['items']:
            scores = sorted(((sim(it['text'], t), i) for i, t in enumerate(texts)), reverse=True)
            s1, i1 = scores[0]
            s2 = scores[1][0] if len(scores) > 1 else 0
            if s1 >= 0.6 and s1 - s2 >= 0.1 and i1 in refs:
                it['reference'] = refs[i1]; added += 1
    data['takhrij_source'] = 'حواشي كتاب حصن المسلم (التخريج والفضل) — rn0x/hisn_almuslim_json'
    json.dump(data, open(path, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    print(f'تخريج مضاف: {added} من {total} ذكراً. أبواب بلا تخريج (تعذّر الربط اليقيني): {len(skipped_ch)}')
    print('، '.join(skipped_ch))

main()
