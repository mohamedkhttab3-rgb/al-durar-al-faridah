#!/usr/bin/env bash
# ينزّل خطوط صفحات مصحف المدينة (QCF V2 — مجمع الملك فهد لطباعة المصحف الشريف) دون أي تعديل
# إلى assets/fonts/qcf2/ قبل البناء. المصدر مثبّت على نسخة محددة من المستودع.
# الترخيص: يسمح المجمع باستخدام المصحف بصيغه المجانية (ومنها خطوط TrueType) في البرامج والمواقع مجاناً
# — https://dm.qurancomplex.gov.sa/copyright-2/
set -eo pipefail
REPO=https://github.com/nuqayah/qpc-fonts.git
COMMIT=8a4f39d563ea69c994416a1692827e38156c548d
DEST=assets/fonts/qcf2
TMP=$(mktemp -d)
git clone --quiet --filter=blob:none --no-checkout "$REPO" "$TMP/q"
git -C "$TMP/q" sparse-checkout set --no-cone '/mushaf-v2/QCF2[0-9][0-9][0-9].ttf'
git -C "$TMP/q" checkout --quiet "$COMMIT"
mkdir -p "$DEST"
cp "$TMP"/q/mushaf-v2/QCF2[0-9][0-9][0-9].ttf "$DEST"/
COUNT=$(ls "$DEST"/QCF2[0-9][0-9][0-9].ttf | wc -l)
if [ "$COUNT" -ne 604 ]; then echo "عدد خطوط الصفحات $COUNT وليس 604" >&2; exit 1; fi
echo "✓ تم تنزيل 604 خطوط صفحات إلى $DEST"
rm -rf "$TMP"
