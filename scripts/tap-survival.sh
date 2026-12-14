#!/usr/bin/env bash
# Lean launch + back check. 320x640, headless with -gpu off (the only mode that survives input).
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

# one tap on the name field, then Enter (saves whatever is in it)
adb shell input tap 160 300
sleep 2
shot 02-after-tap
adb shell input keyevent KEYCODE_ENTER
sleep 4
shot 03-tables
state 03

# open table D5
adb shell input tap 160 364
sleep 5
shot 04-order
state 04

# in-app back control at the top-left of the order header
adb shell input tap 36 57
sleep 4
shot 05-after-inapp-back
state 05

# open D5 again, then system back
adb shell input tap 160 364
sleep 5
shot 06-order-again
state 06
adb shell input keyevent KEYCODE_BACK
sleep 4
shot 07-after-system-back
state 07
ls -l out
