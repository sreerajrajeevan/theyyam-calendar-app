#!/usr/bin/env bash
# Runs integration_test/device_test.dart on the booted emulator and saves
# the log plus a screenshot of the notification shade to device-out/.
set -u
PKG=in.theyyamcalendar.app
mkdir -p device-out
adb shell settings put global window_animation_scale 0 || true
# Grant the Android 13+ notification permission as soon as the test app is installed
# (a real user gets the system "Allow notifications?" prompt instead).
( for i in $(seq 1 600); do adb shell pm grant $PKG android.permission.POST_NOTIFICATIONS >/dev/null 2>&1; sleep 1; done ) &
GRANT=$!
flutter test integration_test/device_test.dart -d emulator-5554 --reporter expanded 2>&1 | tee device-out/test.log
STATUS=${PIPESTATUS[0]}
kill $GRANT 2>/dev/null || true
adb shell cmd statusbar expand-notifications || true
sleep 3
adb exec-out screencap -p > device-out/notification-shade.png || true
adb shell dumpsys notification --noredact | grep -A3 "Theyyam" > device-out/notifications.txt || true
adb shell dumpsys package $PKG | grep -i "POST_NOTIFICATIONS" > device-out/permission.txt || true
echo "exit=$STATUS" > device-out/status.txt
exit 0
