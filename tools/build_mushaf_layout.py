#!/usr/bin/env python3
"""
يبني assets/data/mushaf_pages.json: تخطيط صفحات مصحف المدينة (604 صفحة × 15 سطراً)
حتى تُعرض كل صفحة بنفس توزيع الكلمات على الأسطر كما في المصحف المطبوع.

المصادر:
  • النص: assets/data/quran.json (نص مجمع الملك فهد، hafsData v18، دون أي تعديل).
  • توزيع الكلمات على الأسطر: https://github.com/mohamadhajjrabee/quran-qcf4  → pages/NNN.json
    (تخطيط مصحف المدينة، مجمع الملك فهد). يطابق بداية ونهاية كل آية فيه حقلَي
    line_start و line_end في ملف المجمع hafsData_v18 لجميع الآيات الـ 6236، ويتحقق السكربت من ذلك.

الاستخدام:
    python3 tools/build_mushaf_layout.py assets/data/quran.json path/to/hafsData_v18.json \
        path/to/quran-qcf4/pages assets/data/mushaf_pages.json

يتحقق السكربت قبل الكتابة من:
  • أن إعادة تركيب كل آية من كلمات الأسطر تعطي نص الآية حرفاً بحرف كما في quran.json.
  • أن كل كلمة وُضعت في نفس الصفحة والسطر اللذين في تخطيط المصحف.
  • أن أول سطر وآخر سطر لكل آية يطابقان line_start و line_end في ملف المجمع.

الصيغة الناتجة: {"pages": [صفحة1, ...]}، والصفحة قائمة أسطر (15، أو 8 في الصفحتين الأولى والثانية):
  ["H", رقم_السورة]   سطر عنوان السورة
  ["B", رقم_السورة]   سطر البسملة
  [[سورة, آية, [كلمات...], 1|0], ...]   سطر نص: مقاطع آيات؛ 1 = رقم الآية (نهايتها) يقع في هذا السطر
  []                  سطر فارغ (إن وُجد)
"""
import json
import re
import sys

NBSP = "\xa0"
DIGITS = str.maketrans("0123456789", "٠١٢٣٤٥٦٧٨٩")
SAJDAH_PLACEHOLDER = "#1969"
# كلمات يكتبها المجمع موصولة ويفصلها ملف التخطيط إلى كلمتين: (سورة، آية) ← موضع الكلمة الأولى من الاثنتين.
#   15:7 «لَّوۡمَا»  ·  27:20 «مَالِيَ»  ·  36:22 «وَمَالِيَ»
MERGED = {(15, 7): 1, (27, 20): 4, (36, 22): 1}   # علامة السجدة يضعها ملف التخطيط ككلمة مستقلة؛ هي داخل الكلمة في نص المجمع


def fail(msg):
    print("خطأ:", msg, file=sys.stderr)
    sys.exit(1)


def split_ayah(text, aya):
    """يفصل نص الآية إلى كلمات + رقمها. «۞» تُلحق بالكلمة التي بعدها كما في المصحف."""
    num = str(aya).translate(DIGITS)
    if not text.endswith(NBSP + num):
        fail(f"نهاية غير متوقعة للآية {aya}: {text[-12:]!r}")
    body = text[: -len(NBSP + num)]
    parts = body.split(" ")
    words = []
    pending = ""
    for p in parts:
        if p == "":
            fail(f"مسافة مزدوجة في الآية {aya}")
        if p == "۞":
            pending = p + " "
            continue
        words.append(pending + p)
        pending = ""
    if pending:
        fail(f"«۞» في آخر الآية {aya}")
    return words, num


def main():
    if len(sys.argv) != 5:
        fail("الاستخدام: build_mushaf_layout.py quran.json hafsData_v18.json qcf4/pages out.json")
    quran_path, v18_path, pages_dir, out_path = sys.argv[1:]

    quran = json.load(open(quran_path, encoding="utf-8"))
    text = {(s["n"], a["n"]): a["t"] for s in quran["surahs"] for a in s["ayahs"]}
    v18 = json.load(open(v18_path, encoding="utf-8-sig"))
    v18_lines = {(r["sora"], r["aya_no"]): (r["page"], r["line_start"], r["line_end"]) for r in v18}
    if len(text) != 6236 or len(v18_lines) != 6236:
        fail("عدد الآيات ليس 6236")
    for k, (p, *_rest) in v18_lines.items():
        pass

    # 1) مواضع كلمات كل آية في تخطيط المصحف: (صفحة، سطر) لكل كلمة، وموضع رقم الآية.
    word_pos = {}
    end_pos = {}
    page_lines = {}
    for page in range(1, 605):
        d = json.load(open(f"{pages_dir}/{page:03d}.json", encoding="utf-8"))
        if d.get("page") != page:
            fail(f"رقم صفحة غير متطابق في {page}")
        lines = {}
        for ln in d["lines"]:
            n = int(ln["line"])
            kinds = [w["type"] for w in ln["words"]]
            if "surah_header" in kinds:
                lines[n] = ("H", None)
            elif "bismillah" in kinds:
                lines[n] = ("B", None)
            else:
                lines[n] = ("T", None)
            for w in ln["words"]:
                if w["type"] in ("surah_header", "bismillah", "quarter"):
                    continue
                s, a = map(int, w["verse_key"].split(":"))
                if w["type"] == "end":
                    end_pos[(s, a)] = (page, n)
                elif w["type"] == "word":
                    if w["text"] == SAJDAH_PLACEHOLDER:
                        continue
                    word_pos.setdefault((s, a), []).append((page, n))
                else:
                    fail(f"نوع غير معروف {w['type']} في صفحة {page}")
        page_lines[page] = lines

    # 2) توزيع كلمات نص المجمع على الأسطر.
    placed = {}  # (page, line) -> list of [s, a, words, end]
    header_surah = {}
    for (s, a), t in sorted(text.items()):
        words, num = split_ayah(t, a)
        pos = word_pos.get((s, a), [])
        if (s, a) in MERGED:
            i = MERGED[(s, a)] - 1
            if pos[i] != pos[i + 1]:
                fail(f"الكلمتان الموصولتان في {s}:{a} ليستا في سطر واحد")
            pos = pos[:i + 1] + pos[i + 2:]
        if len(pos) != len(words):
            fail(f"اختلاف عدد الكلمات في {s}:{a} ({len(words)} مقابل {len(pos)})")
        if (s, a) not in end_pos:
            fail(f"لا موضع لرقم الآية {s}:{a}")
        first, last = pos[0], end_pos[(s, a)]
        page, ls, le = v18_lines[(s, a)]
        if first != (page, ls) or (last[0], last[1]) != (page if last[0] == page else last[0], le):
            fail(f"بداية/نهاية الآية {s}:{a} لا تطابق ملف المجمع: {first},{last} مقابل {(page, ls, le)}")
        if last[0] != first[0] and v18_lines[(s, a)][0] == first[0]:
            # آية تمتد إلى الصفحة التالية: line_end في ملف المجمع سطر في صفحة النهاية
            pass
        # تجميع الكلمات المتتالية في نفس السطر
        for i, w in enumerate(words):
            key = pos[i]
            segs = placed.setdefault(key, [])
            if segs and segs[-1][0] == s and segs[-1][1] == a:
                segs[-1][2].append(w)
            else:
                segs.append([s, a, [w], 0])
        segs = placed.setdefault(last, [])
        if segs and segs[-1][0] == s and segs[-1][1] == a:
            segs[-1][3] = 1
        else:
            segs.append([s, a, [], 1])

    # 3) بناء الصفحات بالترتيب، مع عناوين السور والبسملة.
    first_ayah_line = {}
    for (s, a), pos in word_pos.items():
        if a == 1:
            first_ayah_line[s] = pos[0]
    pages = []
    for page in range(1, 605):
        lines = page_lines[page]
        count = max(lines)
        expected = 8 if page in (1, 2) else 15
        if count != expected:
            fail(f"الصفحة {page} فيها {count} سطراً والمتوقع {expected}")
        out = []
        for n in range(1, count + 1):
            kind = lines.get(n, ("E", None))[0]
            if kind in ("H", "B"):
                # السورة التي يسبقها هذا العنوان: أول سورة تبدأ بعده في نفس الصفحة أو أول الصفحة التالية
                target = None
                for s in range(1, 115):
                    p, ln = first_ayah_line[s]
                    if (p, ln) > (page, n):
                        target = s
                        break
                if target is None:
                    fail(f"عنوان بلا سورة في صفحة {page} سطر {n}")
                out.append([kind, target])
            elif kind == "T":
                segs = placed.get((page, n))
                if not segs:
                    fail(f"سطر نص فارغ: صفحة {page} سطر {n}")
                out.append(segs)
            else:
                out.append([])
        pages.append(out)

    # 4) تحقق نهائي: إعادة تركيب كل آية من الأسطر = النص الأصلي حرفاً بحرف.
    rebuilt = {}
    ends = {}
    headers = []
    for pi, pg in enumerate(pages, start=1):
        for li, line in enumerate(pg, start=1):
            if line and isinstance(line[0], str):
                headers.append((line[0], line[1]))
                continue
            for s, a, ws, e in line:
                rebuilt.setdefault((s, a), []).extend(ws)
                if e:
                    ends[(s, a)] = ends.get((s, a), 0) + 1
                if ws and pi != v18_lines[(s, a)][0] and not (pi > v18_lines[(s, a)][0]):
                    fail(f"صفحة غير صحيحة للآية {s}:{a}")
    for (s, a), t in text.items():
        num = str(a).translate(DIGITS)
        if ends.get((s, a)) != 1:
            fail(f"رقم الآية {s}:{a} ظهر {ends.get((s, a))} مرة")
        if " ".join(rebuilt[(s, a)]) + NBSP + num != t:
            fail(f"إعادة تركيب الآية {s}:{a} لا تطابق النص")
    hs = [s for k, s in headers if k == "H"]
    bs = [s for k, s in headers if k == "B"]
    if hs != list(range(1, 115)):
        fail(f"عناوين السور غير مكتملة: {len(hs)}")
    if bs != [s for s in range(2, 115) if s != 9]:
        fail(f"البسملات غير صحيحة: {len(bs)}")

    with open(out_path, "w", encoding="utf-8") as f:
        json.dump({
            "source": "تخطيط مصحف المدينة (مجمع الملك فهد) — 604 صفحة، 15 سطراً؛ النص من hafsData v18",
            "pages": pages,
        }, f, ensure_ascii=False, separators=(",", ":"))
    words = sum(len(v) for v in rebuilt.values())
    print(f"تم: 604 صفحة، {words} كلمة، 114 عنواناً، {len(bs)} بسملة → {out_path}")


if __name__ == "__main__":
    main()
