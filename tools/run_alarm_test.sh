#!/usr/bin/env bash
# يشغّل اختبار الأذان على المحاكي (يُستدعى من GitHub Actions داخل android-emulator-runner).
set -o pipefail
PKG=com.aldurar.al_durar_al_faridah
adb wait-for-device
adb shell settings put global auto_time 1 || true
# أندرويد 13+: منح إذن الإشعارات فور تثبيت التطبيق (بدون نافذة السؤال)
# (يُكرَّر المنح طوال الاختبار لأن أداة الاختبار قد تعيد تثبيت التطبيق فيضيع الإذن)
(
  for i in $(seq 1 400); do
    adb shell pm grant "$PKG" android.permission.POST_NOTIFICATIONS 2>/dev/null && [ $((i % 30)) -eq 1 ] && echo "granted POST_NOTIFICATIONS"
    sleep 1
  done
) &
flutter test integration_test/adhan_alarm_test.dart -d emulator-5554 --reporter expanded
status=$?
echo "--- dumpsys alarm (our package) ---"
adb shell dumpsys alarm | grep -A3 "$PKG" | head -40 || true
exit $status
