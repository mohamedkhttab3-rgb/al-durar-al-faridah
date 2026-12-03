#!/usr/bin/env python3
"""
يختار 1000 حديث من «رياض الصالحين» للإمام النووي مما خرّجه البخاري أو مسلم أو كلاهما،
ويحفظها في assets/data/hadith_1000.json مقسّمة على أبواب الكتاب.

المصدر:  https://github.com/AhmedBaset/hadith-json  → db/by_book/other_books/riyad_assalihin.json
         (مستخرج من Sunnah.com)

الاستخدام:
    python3 tools/build_hadith.py path/to/riyad_assalihin.json assets/data/hadith_1000.json [العدد=1000]

قواعد الاختيار:
  • يُقبل الحديث فقط إذا كان تخريجه في آخره: «متفق عليه» أو «رواه البخاري» أو «رواه مسلم».
  • تُستبعد الأحاديث التي تبدأ بضمير يعود على حديث سابق («وعنه»، «وعنها») لأنها لا تُفهم منفردة.
  • يُوزَّع العدد على الأبواب بنسبة حجم كل باب، مع الحفاظ على ترتيب الكتاب.

التنظيف (لا يمس المعنى): حذف علامات الاتجاه غير المرئية، توحيد المسافات،
حذف «و» العطف في أول «وعن»، ونقل التخريج من آخر النص إلى حقل المصدر.
"""
import json
import re
import sys

INVISIBLE = re.compile(r"[‎‏‪-‮⁦-⁩]")
TASHKEEL = re.compile(r"[ً-ْٰـ]")
# التخريج في آخر النص: ((متفق عليه)) أو ((رواه مسلم)) ... مع نقطة اختيارية بعده
TAKHRIJ_TAIL = re.compile(r"\(\(\s*([^()]{2,60}?)\s*\)\)\s*\.?\s*$")
TAKHRIJ_ANY = re.compile(r"\(\(\s*([^()]{2,60}?)\s*\)\)")
# اسم الصحابي: من «عن» حتى «رضي الله عنه/عنها/عنهما» دون علامة ترقيم أو «قال» بينهما
NARRATOR = re.compile(
    r"^عن\s+((?:(?!\bقال)[^:،.؛\n\"“”]){3,90}?)\s*،?\s*رضي\s+الله\s+(?:تعالى\s+)?(عنه|عنها|عنهما)\b"
)
# ترقيم داخل الباب في أول النص: «الثالث: عن ...»، «فالأول عن ...»، «وأما الأحاديث؛ فالأول: ...»
ORDINAL_PREFIX = re.compile(
    r"^(?:وأما الأحاديث\s*[؛،:]?\s*)?ف?ال[^\s:]{2,8}(?:\s+(?:عشر|و[^\s:]{3,10}))?\s*:?\s*(?=و?\s?عن)"
)
# نصوص تحيل إلى حديث سابق فلا تُفهم منفردة
REFERS_BACK = re.compile(r"^(?:و?\s?عن(?:ه|ها|هما|هم)\b|فمنها|ومنها)|سبق في باب|الذي سبق")


def fail(msg: str) -> None:
    print(f"خطأ: {msg}", file=sys.stderr)
    sys.exit(1)


SALAWAT = "صلى الله عليه وسلم"
# عيوب نسخ في المصدر:
#  • تكرار مشوّه للصلاة على النبي: «صلى الله عليه وسلمى الله عليه وسلم الله عليه وسلم»
GARBLED_SALAWAT = re.compile(r"صلى الله عليه وسلمى?(?:\s*(?:صلى\s*)?الله عليه(?:\s*وسلمى?)?)+")
#  • رمز ﷺ تحوّل إلى «0»: «فقال رسول الله 0:»
ZERO_SALAWAT = re.compile(r"(رسول الله|النبي)\s+0(?=\s*[:،.])")
#  • رقم حاشية في آخر النص: «… ((متفق عليه)). (24)»
TRAILING_FOOTNOTE = re.compile(r"\s*\(\d{1,3}\)\s*\.?\s*$")
# ما يبقى معيباً بعد الإصلاح يُستبعد من الاختيار
STILL_BROKEN = re.compile(r"وسلمى|\(\d{1,3}\)|\(\(\(|الله عليه وسلم الله عليه")


def repair(text: str) -> str:
    prev = None
    while prev != text:
        prev = text
        text = GARBLED_SALAWAT.sub(SALAWAT, text)
    text = ZERO_SALAWAT.sub(r"\1 " + SALAWAT, text)
    text = TRAILING_FOOTNOTE.sub("", text)
    return re.sub(r"\.{2,}$", ".", text)


def clean(text: str) -> str:
    t = INVISIBLE.sub("", text)
    t = t.replace("\r", "")
    t = re.sub(r"[ \t]+", " ", t)
    t = re.sub(r" *\n *", "\n", t)
    t = re.sub(r"\n{2,}", "\n", t)
    t = re.sub(r"\(\s+\(", "((", t)
    t = re.sub(r"\)\s+\)", "))", t)
    t = re.sub(r"\s+([،.:؛])", r"\1", t)
    return t.strip(" -\n")


def classify(takhrij: str) -> str | None:
    k = TASHKEEL.sub("", takhrij).replace("البخارى", "البخاري").strip(" .،,")
    if k.startswith("متفق عليه"):
        return "متفق عليه (البخاري ومسلم)"
    if re.fullmatch(r"رواه البخاري(?: ومسلم)?", k):
        return "متفق عليه (البخاري ومسلم)" if "ومسلم" in k else "صحيح البخاري"
    if k == "رواه مسلم":
        return "صحيح مسلم"
    return None


def main() -> None:
    if len(sys.argv) not in (3, 4):
        fail("الاستخدام: build_hadith.py <riyad_assalihin.json> <out.json> [العدد]")
    target = int(sys.argv[3]) if len(sys.argv) == 4 else 1000
    with open(sys.argv[1], encoding="utf-8-sig") as f:
        book = json.load(f)

    chapters = {c["id"]: re.sub(r"\s+", " ", c["arabic"].replace("ـ", "")).strip()
                for c in book["chapters"]}
    chapters_en = {c["id"]: " ".join(str(c.get("english") or "").split()) for c in book["chapters"]}
    # كتاب المقدمات (id=0) هو أول الكتاب
    chapter_order = sorted(chapters, key=lambda i: (i != 0, i))

    eligible: dict[int, list[dict]] = {cid: [] for cid in chapter_order}
    for h in sorted(book["hadiths"], key=lambda x: x["idInBook"]):
        text = repair(clean(h.get("arabic") or ""))
        text = ORDINAL_PREFIX.sub("", text, count=1)
        if STILL_BROKEN.search(text):
            continue
        if not text:
            continue
        text = re.sub(r"^و\s+عن\s", "وعن ", text)
        if REFERS_BACK.search(text):
            continue
        tail = TAKHRIJ_TAIL.search(text)
        found = TAKHRIJ_ANY.findall(text)
        if tail:
            source = classify(tail.group(1))
            body = text[: tail.start()].rstrip(" .")
            body = body + "." if not body.endswith(("»", "\"", "”", ".", "!", "؟")) else body
        elif found:
            source = classify(found[-1])
            body = text                      # التخريج في وسط النص (تليه رواية أخرى) — يبقى كما هو
        else:
            continue
        if source is None:
            continue
        if body.startswith("وعن "):
            body = body[1:]
        m = NARRATOR.match(TASHKEEL.sub("", body))
        narrator = ""
        narrator_phrase = ""
        if m:
            # «فلان عن فلان رضي الله عنه»: الصحابي هو الاسم الأخير في السلسلة
            gen = re.split(r"\s+عن\s+", m.group(1).strip(" ،"))[-1]
            # حذف ضبط الحروف بين شرطتين: «-بفتح العين-»
            gen = re.sub(r"\s*-\s*(?:ب(?:فتح|ضم|كسر)|[^-]*(?:المهملة|المعجمة|المثناة))[^-]*-\s*", " ", gen)
            gen = re.sub(r"^أب[يى](?=سعيد|هريرة|موسى|ذر|بكر)", "أبي ", gen)   # «أبيسعيد» في المصدر
            gen = re.sub(r"\s+", " ", gen).strip()
            if not re.search(r"\sأن\s", gen):   # «فلان أن فلاناً...» ليس اسم الصحابي
                narrator = re.sub(r"^أب[يى]\b", "أبو", gen)          # صيغة الرفع لحقل «الراوي»
                narrator_phrase = f"عن {gen} رضي الله {m.group(2)}"   # كما في نص الكتاب
        if h["chapterId"] not in eligible:
            continue
        eligible[h["chapterId"]].append({
            "number": int(h["idInBook"]),
            "text": body,
            "narrator": narrator,
            "narrator_phrase": narrator_phrase,
            "source": source,
            "chapter": chapters[h["chapterId"]],
            "chapter_en": chapters_en.get(h["chapterId"], ""),
            # الترجمة الإنجليزية من السجل نفسه في المصدر (Sunnah.com)
            "text_en": " ".join(str((h.get("english") or {}).get("text") or "").split()),
            "narrator_en": " ".join(str((h.get("english") or {}).get("narrator") or "").split()),
        })

    total_eligible = sum(len(v) for v in eligible.values())
    if total_eligible < target:
        fail(f"المتاح {total_eligible} حديثاً فقط، أقل من {target}")

    # توزيع العدد على الأبواب بالنسبة (طريقة أكبر الباقي)
    raw = {cid: len(v) * target / total_eligible for cid, v in eligible.items()}
    quota = {cid: int(x) for cid, x in raw.items()}
    remaining = target - sum(quota.values())
    for cid in sorted(raw, key=lambda c: raw[c] - quota[c], reverse=True)[:remaining]:
        quota[cid] += 1

    selected = []
    for cid in chapter_order:
        pool = eligible[cid]
        q = quota[cid]
        if q <= 0:
            continue
        # اختيار متباعد بالتساوي داخل الباب للحفاظ على تنوع الموضوعات
        step = len(pool) / q
        picks = [pool[int(i * step)] for i in range(q)]
        selected.extend(picks)

    for i, h in enumerate(selected, start=1):
        h["id"] = i

    data = {
        "source": "رياض الصالحين للإمام النووي — مما رواه البخاري ومسلم (بيانات hadith-json عن Sunnah.com)",
        "hadiths": [{k: h[k] for k in ("id", "number", "chapter", "chapter_en", "text", "text_en", "narrator",
                              "narrator_en", "narrator_phrase", "source")}
                    for h in selected],
    }
    with open(sys.argv[2], "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, separators=(",", ":"))

    by_src: dict[str, int] = {}
    for h in selected:
        by_src[h["source"]] = by_src.get(h["source"], 0) + 1
    with_narr = sum(1 for h in selected if h["narrator"])
    print(f"تم: {len(selected)} حديثاً من {total_eligible} مؤهلاً → {sys.argv[2]}")
    print("  حسب المصدر:", by_src)
    print(f"  الراوي مستخرج لـ {with_narr} حديثاً")


if __name__ == "__main__":
    main()
