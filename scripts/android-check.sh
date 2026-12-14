#!/usr/bin/env bash
# Runs inside reactivecircus/android-emulator-runner (host shell, emulator already booted).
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
  adb shell dumpsys activity activities | grep -E 'topResumedActivity|mResumedActivity' | head -2 > "out/$1-resumed.txt" 2>&1
  if adb shell pidof "$PKG" > "out/$1-pid.txt" 2>&1; then :; else echo "not running" > "out/$1-pid.txt"; fi
  adb shell dumpsys window | grep -E 'mCurrentFocus' | head -1 > "out/$1-focus.txt" 2>&1
  echo "--- $1 ---"
  cat "out/$1-resumed.txt" "out/$1-pid.txt" "out/$1-focus.txt"
}

tapnode() {
  # $1 regex, $2 xml, $3 label
  B=$(tr '>' '\n' < "$2" | grep -E "$1" | head -1 | grep -oE 'bounds="\[[0-9]+,[0-9]+\]\[[0-9]+,[0-9]+\]"' | head -1)
  if [ -z "$B" ]; then echo "no match for $1" > "out/$3-tap.txt"; return 1; fi
  set -- $(echo "$B" | grep -oE '[0-9]+')
  X=$(( ($1 + $3) / 2 ))
  Y=$(( ($2 + $4) / 2 ))
  echo "bounds [$1,$2][$3,$4] center $X,$Y" > "out/$3-tap.txt"
  adb shell input tap "$X" "$Y"
  return 0
}

adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 > out/launch.txt 2>&1
sleep 20
adb exec-out screencap -p > out/01-launch.png
state 01
adb shell uiautomator dump /sdcard/ui1.xml > /dev/null 2>&1
adb pull /sdcard/ui1.xml out/ui1.xml > /dev/null 2>&1

tapnode 'text="(D[0-9]+|Table[^"]*)"' out/ui1.xml open || tapnode 'content-desc="[^"]*(Table|D[0-9]+)[^"]*"' out/ui1.xml open || echo "no table tile found" > out/open-tap.txt
sleep 5
adb exec-out screencap -p > out/02-opened.png
state 02
adb shell uiautomator dump /sdcard/ui2.xml > /dev/null 2>&1
adb pull /sdcard/ui2.xml out/ui2.xml > /dev/null 2>&1

tapnode 'content-desc="[^"]*([Bb]ack|[Nn]avigate up|[Aa]rrow)[^"]*"' out/ui2.xml inappback || tapnode 'text="([Bb]ack|[Nn]avigate up)"' out/ui2.xml inappback || echo "no in-app back control found" > out/inappback-tap.txt
sleep 4
adb exec-out screencap -p > out/03-after-inapp-back.png
state 03

adb shell input keyevent KEYCODE_BACK
sleep 4
adb exec-out screencap -p > out/04-after-system-back.png
state 04

adb shell input keyevent KEYCODE_BACK
sleep 4
adb exec-out screencap -p > out/05-after-second-system-back.png
state 05
adb shell uiautomator dump /sdcard/ui3.xml > /dev/null 2>&1
adb pull /sdcard/ui3.xml out/ui3.xml > /dev/null 2>&1
ls -l out
