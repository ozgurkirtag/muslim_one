#!/usr/bin/env bash
set -euo pipefail
export PATH="$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools:$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"
mkdir -p evidence
export ANDROID_USER_HOME="$HOME/.android" ANDROID_AVD_HOME="$HOME/.android/avd" ANDROID_EMULATOR_HOME="$HOME/.android"
mkdir -p "$ANDROID_AVD_HOME"
sudo chmod 666 /dev/kvm
img='system-images;android-34;default;x86_64'
sdkmanager "emulator" "$img" > /tmp/sdk.log || { tail /tmp/sdk.log; exit 1; }
echo no | avdmanager create avd -n mo -k "$img" -d pixel_5 --force
if [[ ! -f "$ANDROID_AVD_HOME/mo.ini" ]]; then
  src=$(find "$HOME" -name mo.ini -print -quit)
  if [[ -n "$src" ]]; then cp "$src" "$ANDROID_AVD_HOME/mo.ini"; else find "$HOME" -name mo.avd; exit 1; fi
fi
emulator -list-avds
set -x
emulator @mo -no-window -no-audio -no-boot-anim -gpu swiftshader_indirect -no-snapshot -camera-back none -camera-front none > /tmp/emu.log 2>&1 &
emu=$!
trap 'adb emu kill || true' EXIT
for i in {1..120}; do
  kill -0 "$emu" || { tail -20 /tmp/emu.log; exit 1; }
  if [[ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" == 1 ]]; then break; fi
  sleep 3
done
adb root
adb wait-for-device
adb shell input keyevent 82
adb shell svc wifi disable
adb shell svc data disable
adb shell cmd connectivity airplane-mode enable
sleep 3
adb shell cmd connectivity airplane-mode | grep enabled
pkg=com.kirtagapps.muslimone
prefs=/data/data/$pkg/shared_prefs/FlutterSharedPreferences.xml
adb logcat -c
check() {
  adb shell dumpsys package "$pkg" > /tmp/package
  grep "versionCode=$2 " /tmp/package
  grep -q CounterWidget /tmp/package
  grep -q PrayerWidget /tmp/package
  adb shell am start -S -W -n "$pkg/.MainActivity"
  sleep 13
  adb exec-out screencap -p > "evidence/$1.png"
  adb shell pidof "$pkg"
  adb shell dumpsys activity activities > /tmp/ui
  grep -Ei '(topResumedActivity|mResumedActivity).*com.kirtagapps.muslimone' /tmp/ui
  adb shell uiautomator dump /sdcard/window.xml
  adb exec-out cat /sdcard/window.xml > /tmp/window.xml
  grep -Eq "SubhanAllah|Daily goal|Günlük hedef|Last 7 days|Muslim One|MO-QA" /tmp/window.xml
  echo "Foreground and rendered $1"
}
adb install old.apk
check baseline 14
adb shell am force-stop "$pkg"
adb shell mkdir -p "$(dirname "$prefs")"
adb shell "cat > $prefs" <<'XML'
<?xml version='1.0' encoding='utf-8' standalone='yes' ?>
<map>
<long name="flutter.digital_tasbih_count" value="27" />
<long name="flutter.dayGoal" value="81" />
<string name="flutter.selected_app_theme">light</string>
<string name="flutter.digital_tasbih_dhikr_name">MO-QA</string>
<long name="flutter.day.2026-01-01" value="42" />
</map>
XML
adb shell "chown \$(stat -c %u /data/data/$pkg) $prefs $(dirname "$prefs"); restorecon $prefs"
check seeded 14
grep -q MO-QA /tmp/window.xml
adb install -r new.apk
check upgraded 15
grep -q MO-QA /tmp/window.xml
adb exec-out cat "$prefs" > /tmp/prefs
python3 - <<'PY'
import xml.etree.ElementTree as ET
p={e.get('name'): e.get('value',e.text) for e in ET.parse('/tmp/prefs').getroot()}
for k,v in [('digital_tasbih_count','27'),('dayGoal','81'),('selected_app_theme','light'),('digital_tasbih_dhikr_name','MO-QA'),('day.2026-01-01','42')]:
    assert p['flutter.'+k]==v,k
print("Upgrade data OK")
PY
adb uninstall "$pkg"
adb install new.apk
check clean 15
adb shell input swipe 460 1850 460 465 550
sleep 2
adb exec-out screencap -p > evidence/features.png
adb shell input swipe 460 1850 460 190 540
sleep 2
adb exec-out screencap -p > evidence/tools.png
if grep -q MO-QA /tmp/window.xml; then exit 1; fi
check restart 15
adb logcat -d -b crash > /tmp/crashes
adb logcat -d > /tmp/log
if grep -q "$pkg" /tmp/crashes || grep -E 'ANR in com.kirtagapps.muslimone|E/flutter.*Unhandled Exception|E flutter.*Unhandled Exception' /tmp/log; then
  echo "Crash, ANR or unhandled Flutter exception"; exit 1
fi
echo "Android 14 clean startup, restart and 14 to 15 upgrade OK"
