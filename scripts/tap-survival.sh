#!/usr/bin/env bash
# Full back-check sequence on a headless emulator that now survives input (-gpu off).
# 320x640 screen. App is a WebView, so taps are by pixel.
set -x
PKG="${PKG:-com.chaikatha.pos}"
mkdir -p out
adb wait-for-device
adb shell wm size > out/screen.txt 2>&1
adb shell wm density >> out/screen.txt 2>&1
adb shell getprop ro.build.version.sdk >> out/screen.txt 2>&1
adb install -r app.apk > out/install.txt 2>&1
adb shell dumpsys package "$PKG" | grep -E 'versionCode|versionName' > out/package.txt 2>&1

state() {
  adb shell dumpsys activity activities | grep -E 'topResumedActivity' | head -1 > "out/$1-resumed.txt" 2>&1
  if adb shell pidof "$PKG" > "out/$1-pid.txt" 2>&1; then :; else echo "not running" > "out/$1-pid.txt"; fi
  adb devices >> "out/$1-pid.txt" 2>&1
  echo "--- $1 ---"; cat "out/$1-resumed.txt" "out/$1-pid.txt"
}
shot() {
  adb shell screencap -p "/sdcard/$1.png" >> "out/$1-err.txt" 2>&1
  adb pull "/sdcard/$1.png" "out/$1.png" >> "out/$1-err.txt" 2>&1
  echo "shot $1: $(wc -c < "out/$1.png" 2>/dev/null || echo 0) bytes"
}

adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 > out/launch.txt 2>&1
sleep 20
shot 01-launch
state 01

# first-run dialog: focus the field, clear it, type a real name, Enter saves it
adb shell input tap 160 300
sleep 1
adb shell input keyevent KEYCODE_MOVE_END
for i in $(seq 1 14); do adb shell input keyevent 67; done
adb shell input text 'Ravi'
sleep 1
shot 02-name-typed
adb shell input keyevent KEYCODE_ENTER
sleep 4
shot 03-tables
state 03

# open table D5 (middle of the second row)
adb shell input tap 160 364
sleep 6
shot 04-order
state 04

# in-app back control, top-left of the order screen header
adb shell input tap 36 57
sleep 4
shot 05-after-inapp-back
state 05

# open D5 again, then system back
adb shell input tap 160 364
sleep 6
shot 06-order-again
state 06
adb shell input keyevent KEYCODE_BACK
sleep 4
shot 07-after-system-back
state 07

# one more system back from the tables screen
adb shell input keyevent KEYCODE_BACK
sleep 4
shot 08-after-second-system-back
state 08
ls -l out
