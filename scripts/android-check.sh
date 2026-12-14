#!/usr/bin/env bash
# Runs inside reactivecircus/android-emulator-runner (host shell, emulator booted).
set -x
PKG="${PKG:-com.chaikatha.pos}"
mkdir -p out
adb wait-for-device
# normal phone geometry instead of the AVD's 320x640 default
adb shell wm size 1080x1920
adb shell wm density 440
sleep 3
adb shell wm size > out/screen.txt 2>&1
adb shell wm density >> out/screen.txt 2>&1
adb shell getprop ro.build.version.sdk >> out/screen.txt 2>&1
adb install -r app.apk > out/install.txt 2>&1
adb shell dumpsys package "$PKG" | grep -E 'versionCode|versionName' > out/package.txt 2>&1

state() {
  adb shell dumpsys activity activities | grep -E 'topResumedActivity' | head -1 > "out/$1-resumed.txt" 2>&1
  if adb shell pidof "$PKG" > "out/$1-pid.txt" 2>&1; then :; else echo "not running" > "out/$1-pid.txt"; fi
  echo "--- $1 ---"; cat "out/$1-resumed.txt" "out/$1-pid.txt"
}

dumpui() {
  adb shell uiautomator dump "/sdcard/$1.xml" > /dev/null 2>&1
  adb pull "/sdcard/$1.xml" "out/$1.xml" > /dev/null 2>&1
  tr '>' '\n' < "out/$1.xml" | grep -oE '(text|content-desc)="[^"]+"' | sort -u | head -40 > "out/$1-labels.txt" 2>&1
}

tapnode() {
  # $1 regex, $2 xml, $3 label
  B=$(tr '>' '\n' < "out/$2.xml" | grep -E "$1" | head -1 | grep -oE 'bounds="\[[0-9]+,[0-9]+\]\[[0-9]+,[0-9]+\]"' | head -1)
  if [ -z "$B" ]; then echo "no match for $1" > "out/$3-tap.txt"; return 1; fi
  set -- $(echo "$B" | grep -oE '[0-9]+')
  X=$(( ($1 + $3) / 2 )); Y=$(( ($2 + $4) / 2 ))
  echo "bounds [$1,$2][$3,$4] center $X,$Y" > "out/$3-tap.txt"
  adb shell input tap "$X" "$Y"
  return 0
}

adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 > out/launch.txt 2>&1
sleep 20
adb exec-out screencap -p > out/01-launch.png
state 01
dumpui ui1

# 1. first-run dialog: type a real name, then save
tapnode 'class="android.widget.EditText"' ui1 field || true
sleep 1
adb shell input keyevent KEYCODE_MOVE_END
for i in $(seq 1 12); do adb shell input keyevent 67; done
adb shell input text 'Ravi'
sleep 1
adb exec-out screencap -p > out/02-name-typed.png
tapnode 'text="[Ss]ave my name"' ui1 save || tapnode 'text="[Ss]ave"' ui1 save || true
sleep 4
adb exec-out screencap -p > out/03-tables.png
state 03
dumpui ui3

# 2. open a table tile
tapnode 'text="(D[0-9]+)"' ui3 opentable || tapnode 'text="[0-9]+"' ui3 opentable || true
sleep 5
adb exec-out screencap -p > out/04-order.png
state 04
dumpui ui4

# 3. in-app back control in the order screen header
tapnode 'content-desc="[^"]*([Bb]ack|[Nn]avigate up|[Aa]rrow)' ui4 inappback || tapnode 'text="([Bb]ack|[Nn]avigate up)"' ui4 inappback || echo "no in-app back control found" > out/inappback-tap.txt
sleep 4
adb exec-out screencap -p > out/05-after-inapp-back.png
state 05

# 4. open the table again, then use system back
tapnode 'text="(D[0-9]+)"' ui3 opentable2 || true
sleep 5
adb exec-out screencap -p > out/06-order-again.png
state 06
adb shell input keyevent KEYCODE_BACK
sleep 4
adb exec-out screencap -p > out/07-after-system-back.png
state 07
dumpui ui7
ls -l out
