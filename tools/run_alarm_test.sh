#!/usr/bin/env bash
# يشغّل اختبار الأذان على المحاكي (يُستدعى من GitHub Actions داخل android-emulator-runner).
set -o pipefail
PKG=com.aldurar.al_durar_al_faridah
adb wait-for-device
adb shell settings put global auto_time 1 || true
# أندرويد 13+: منح إذن الإشعارات فور تثبيت التطبيق (بدون نافذة السؤال)
(
  for i in $(seq 1 300); do
    if adb shell pm grant "$PKG" android.permission.POST_NOTIFICATIONS 2>/dev/null; then
      echo "granted POST_NOTIFICATIONS"; break
    fi
    sleep 2
  done
) &
flutter test integration_test/adhan_alarm_test.dart -d emulator-5554 --reporter expanded
status=$?
echo "--- dumpsys alarm (our package) ---"
adb shell dumpsys alarm | grep -A3 "$PKG" | head -40 || true
exit $status
