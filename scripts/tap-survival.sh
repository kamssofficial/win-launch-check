#!/usr/bin/env bash
# Launch + back check on 512. 320x640, headless -gpu off.
set -x
PKG="${PKG:-com.chaikatha.pos}"
mkdir -p out
adb wait-for-device
adb shell wm size > out/screen.txt 2>&1
adb shell getprop ro.build.version.sdk >> out/screen.txt 2>&1
adb install -r app.apk > out/install.txt 2>&1
adb shell dumpsys package "$PKG" | grep -E 'versionCode|versionName' > out/package.txt 2>&1

shot() {
  adb shell screencap -p "/sdcard/$1.png" >> "out/$1-err.txt" 2>&1
  adb pull "/sdcard/$1.png" "out/$1.png" >> "out/$1-err.txt" 2>&1
  echo "shot $1: $(wc -c < "out/$1.png" 2>/dev/null || echo 0) bytes"
}
state() {
  adb shell dumpsys activity activities | grep -E 'topResumedActivity' | head -1 > "out/$1-resumed.txt" 2>&1
  if adb shell pidof "$PKG" > "out/$1-pid.txt" 2>&1; then :; else echo "not running" > "out/$1-pid.txt"; fi
  echo "--- $1 ---"; cat "out/$1-resumed.txt" "out/$1-pid.txt"
}

adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 > out/launch.txt 2>&1
sleep 20
shot 01-launch
state 01

# open table D5 (the order screen focuses its search field, so the keyboard opens)
adb shell input tap 160 364
sleep 5
shot 02-order
state 02

# first system back: expected to close the keyboard only
adb shell input keyevent KEYCODE_BACK
sleep 3
shot 03-back-1
state 03

# second system back: expected to leave the order screen for the tables
adb shell input keyevent KEYCODE_BACK
sleep 4
shot 04-back-2
state 04

# open D5 again, then use the in-app back arrow in the header
adb shell input tap 160 364
sleep 5
shot 05-order-again
state 05
adb shell input tap 36 90
sleep 4
shot 06-after-inapp-back
state 06
ls -l out
