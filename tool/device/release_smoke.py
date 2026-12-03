"""Drives the real *release* APK (R8-shrunk, obfuscated) on the emulator like a user:
English -> search "Muthappan" -> open an upcoming festival -> Remind Me -> Save.
Checks that the reminder alarms were registered and nothing crashed.
Writes screenshots and results to device-out/release/."""
import os, re, subprocess, sys, time, xml.etree.ElementTree as ET

PKG = 'in.theyyamcalendar.app'
OUT = 'device-out/release'
os.makedirs(OUT, exist_ok=True)
log = open(f'{OUT}/steps.txt', 'w')


def sh(cmd, check=False):
    r = subprocess.run(cmd, shell=True, capture_output=True, text=True)
    return r.stdout + r.stderr


def say(*a):
    print(*a); print(*a, file=log); log.flush()


def shot(name):
    sh(f'adb exec-out screencap -p > {OUT}/{name}.png')


def nodes():
    sh('adb shell uiautomator dump /sdcard/ui.xml')
    xml = sh('adb shell cat /sdcard/ui.xml')
    xml = xml[xml.find('<?xml'):]
    try:
        root = ET.fromstring(xml)
    except ET.ParseError:
        return []
    out = []
    for n in root.iter('node'):
        label = (n.get('content-desc') or '') + ' ' + (n.get('text') or '')
        m = re.findall(r'\d+', n.get('bounds', ''))
        if len(m) == 4:
            x1, y1, x2, y2 = map(int, m)
            out.append((label.strip(), (x1 + x2) // 2, (y1 + y2) // 2))
    return out


def tap_label(pred, name, tries=4, swipe=False):
    for k in range(tries):
        for label, x, y in nodes():
            if pred(label, y):
                say(f'tap {name}: "{label[:60]}" at {x},{y}')
                sh(f'adb shell input tap {x} {y}')
                return True
        if swipe:
            sh(f'adb shell input swipe {W // 2} {int(H * 0.8)} {W // 2} {int(H * 0.4)} 400')
        time.sleep(2)
    say(f'NOT FOUND: {name}')
    return False


m = re.search(r'(\d+)x(\d+)', sh('adb shell wm size'))
W, H = (int(m.group(1)), int(m.group(2))) if m else (1080, 2400)
sh('adb shell cmd statusbar collapse')  # the debug test run leaves the shade open
sh('adb shell input keyevent KEYCODE_HOME')
sh('adb shell settings put system screen_off_timeout 1800000')
sh(f'adb shell pm grant {PKG} android.permission.POST_NOTIFICATIONS')
sh('adb logcat -c')
sh(f'adb shell monkey -p {PKG} -c android.intent.category.LAUNCHER 1')
time.sleep(14)
shot('1-start')
tap_label(lambda l, y: l == 'English' or l.startswith('English'), 'English', tries=3)
time.sleep(5)
shot('2-home')
tap_label(lambda l, y: 'Search Theyyam' in l, 'search')
time.sleep(2)
sh('adb shell input text Muthappan')
time.sleep(3)
sh('adb shell input keyevent KEYCODE_ENTER')  # close the keyboard
time.sleep(3)
shot('3-search')
# an upcoming (not ongoing) festival, so the reminder times are still ahead
ok = tap_label(lambda l, y: re.search(r'\bDEC\b|December', l, re.I) and 'Ongoing' not in l and y > 500,
               'festival card', tries=6, swipe=True)
time.sleep(5)
shot('4-festival')
ok = tap_label(lambda l, y: l.startswith('Remind Me'), 'Remind Me', tries=6, swipe=True) and ok
time.sleep(3)
shot('5-sheet')
ok = tap_label(lambda l, y: 'Save reminder' in l, 'Save reminder') and ok
time.sleep(1)
saved = any('Reminder saved' in l for l, _, _ in nodes())
shot('6-saved')
alarms = sh(f'adb shell dumpsys alarm | grep -c {PKG}').strip()
crash = sh('adb logcat -d -b crash')
errors = [l for l in sh('adb logcat -d').splitlines()
          if re.search(r'FATAL|Missing type parameter|ClassNotFound|NoSuchMethod|PlatformException', l)]
say(f'RESULT flow_ok={ok} snackbar_saved={saved} alarm_lines={alarms} crash_lines={len(crash.strip().splitlines())} error_lines={len(errors)}')
open(f'{OUT}/errors.txt', 'w').write(crash + '\n'.join(errors))
