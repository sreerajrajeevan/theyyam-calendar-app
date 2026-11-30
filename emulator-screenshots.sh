#!/usr/bin/env bash
set -euo pipefail

mkdir -p screenshots
adb shell wm size 1080x1920
adb shell wm density 420
adb shell cmd statusbar expand-notifications >/dev/null 2>&1 || true
adb shell cmd statusbar collapse >/dev/null 2>&1 || true
adb shell settings put global sysui_demo_allowed 1
adb shell am broadcast -a com.android.systemui.demo -e command enter
adb shell am broadcast -a com.android.systemui.demo -e command clock -e hhmm 0941
adb shell am broadcast -a com.android.systemui.demo -e command battery -e level 100 -e plugged false
adb install app-release.apk
adb shell am start -n in.theyyamcalendar.app/in.theyyamcalendar.app.MainActivity

tap_text() {
  local label=$1 attempt
  for attempt in {1..10}; do
    adb shell uiautomator dump /sdcard/qa.xml >/dev/null 2>&1 || true
    if adb exec-out cat /sdcard/qa.xml > "$RUNNER_TEMP/qa.xml" && python3 - "$RUNNER_TEMP/qa.xml" "$label" <<'PY'
import re
import subprocess
import sys
import xml.etree.ElementTree as ET

try:
    ui = ET.parse(sys.argv[1])
except ET.ParseError:
    sys.exit(1)
label = sys.argv[2]
for node in ui.iter("node"):
    values = (node.get("text") or "", node.get("content-desc") or "")
    if any(label in value.splitlines() for value in values):
        left, top, right, bottom = map(int, re.findall(r"\d+", node.attrib["bounds"]))
        if right > left and bottom > top:
            subprocess.run(["adb", "shell", "input", "tap",
                            str((left + right) // 2), str((top + bottom) // 2)], check=True)
            sys.exit(0)
sys.exit(1)
PY
    then
      return
    fi
    sleep 1
  done
  echo "Could not locate $label"
  adb exec-out screencap -p > screenshots/diagnostic.png
  return 1
}

capture() {
  sleep 2
  adb exec-out screencap -p > "screenshots/$1.png"
}

tap_text English
tap_text Home
capture 01-home
tap_text Calendar
capture 02-calendar
tap_text Explore
capture 03-explore
