#!/usr/bin/env bash
# Minimal harness probe: install, launch, one tap, and check the device survives it.
set -x
PKG="${PKG:-com.chaikatha.pos}"
mkdir -p out
adb wait-for-device
adb devices > out/devices-boot.txt 2>&1
adb shell wm size >> out/devices-boot.txt 2>&1
adb shell getprop ro.build.version.sdk >> out/devices-boot.txt 2>&1
echo "DISPLAY=$DISPLAY" >> out/devices-boot.txt
adb install -r app.apk > out/install.txt 2>&1
adb shell dumpsys package "$PKG" | grep -E 'versionCode|versionName' > out/package.txt 2>&1

shot() {
  adb shell screencap -p "/sdcard/$1.png" >> "out/$1-err.txt" 2>&1
  adb pull "/sdcard/$1.png" "out/$1.png" >> "out/$1-err.txt" 2>&1
  adb devices >> "out/$1-err.txt" 2>&1
  echo "shot $1: $(wc -c < "out/$1.png" 2>/dev/null || echo 0) bytes"
}

adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 > out/launch.txt 2>&1
sleep 20
shot 01-launch
adb devices > out/devices-before-tap.txt 2>&1
adb shell pidof "$PKG" > out/pid-before-tap.txt 2>&1 || echo "not running" > out/pid-before-tap.txt

# one single tap on the name field
adb shell input tap 160 300 > out/tap-out.txt 2>&1
sleep 4

shot 02-after-tap
adb devices > out/devices-after-tap.txt 2>&1
adb shell pidof "$PKG" > out/pid-after-tap.txt 2>&1 || echo "not running" > out/pid-after-tap.txt
adb shell dumpsys activity activities | grep -E 'topResumedActivity' | head -1 > out/resumed-after-tap.txt 2>&1
adb shell input keyevent KEYCODE_ENTER > out/enter-out.txt 2>&1
sleep 3
shot 03-after-enter
adb shell pidof "$PKG" > out/pid-after-enter.txt 2>&1 || echo "not running" > out/pid-after-enter.txt
adb devices > out/devices-after-enter.txt 2>&1
ls -l out
