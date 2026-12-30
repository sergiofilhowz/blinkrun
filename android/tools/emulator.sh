#!/bin/bash
# emulator.sh APP.apk TESTS.apk CLASSES OUT [settle]: the same classes on an emulator, booted as the app's CI boots it, each in
# its own `am instrument`. AVD: its name (kova_fold); AVDS: the folder it is in (~/.local/share/blinkrun/android/avd). What it costs is read from its own cgroup. Only ever touches emulator-$PORT, which it starts and stops.
if [ -z "$KOVA_SCOPE" ]; then
  exec env KOVA_SCOPE=1 systemd-run --user --scope --quiet -p MemoryAccounting=yes -p MemoryMax=${MAX:-12G} "$0" "$@"
fi
APP=$1 TESTS=$2 LIST=$3 OUT=$4 SETTLE=${5:-0}; PORT=${PORT:-5586}; S=emulator-$PORT; SDK=${ANDROID_HOME:-$HOME/Android/Sdk}; ADB=$SDK/platform-tools/adb
G=/sys/fs/cgroup$(cut -d: -f3 /proc/self/cgroup); mkdir -p "$OUT"; export ANDROID_AVD_HOME=${AVDS:-${BLINKRUN_ANDROID_HOME:-$HOME/.local/share/blinkrun/android}/avd}
$ADB devices | grep -q "^$S" && { echo "$S is somebody's"; exit 1; }
T0=$(date +%s.%N); C0=0; PT=$T0
mark() { local t=$(date +%s.%N) c=$(awk '/usage_usec/{print $2}' $G/cpu.stat); awk -v l="$1" -v t=$t -v p=$PT -v c=$c -v q=$C0 -v a=$(awk '/^anon /{print $2}' $G/memory.stat) -v s=$(awk '/^shmem /{print $2}' $G/memory.stat) -v m=$(cat $G/memory.peak) 'BEGIN{printf "%-10s %7.1f s  %8.1f s cpu  anon %5.0f MB  shmem %5.0f MB  peak %5.0f MB\n", l, t-p, (c-q)/1e6, a/1048576, s/1048576, m/1048576}' | tee -a "$OUT/marks.txt"; PT=$t C0=$c; }
: > "$OUT/marks.txt"
$SDK/emulator/emulator -avd ${AVD:-kova_fold} -port $PORT -no-window -gpu swiftshader_indirect -no-snapshot -wipe-data -no-audio -no-boot-anim -no-metrics > "$OUT/emulator.log" 2>&1 < /dev/null & E=$!
stop() { $ADB -s $S emu kill > /dev/null 2>&1; for i in $(seq 1 20); do kill -0 $E 2>/dev/null || return; sleep 1; done; kill $E; }
trap stop EXIT
for i in $(seq 1 300); do [ "$($ADB -s $S shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ] && break; kill -0 $E 2>/dev/null || { tail -5 "$OUT/emulator.log"; exit 1; }; sleep 1; done
mark boot
$ADB -s $S shell settings put global stay_on_while_plugged_in 7; $ADB -s $S shell wm dismiss-keyguard; $ADB -s $S emu unfold > /dev/null 2>&1
sleep $SETTLE; [ $SETTLE != 0 ] && mark settle
$ADB -s $S install -r -g "$APP" > /dev/null && $ADB -s $S install -r -g "$TESTS" > /dev/null; mark install
P=$($SDK/build-tools/36.0.0/aapt2 dump packagename "$APP"); R=$($ADB -s $S shell pm list instrumentation | tr -d '\r' | sed -n "s/^instrumentation:\(.*\) (target=$P)$/\1/p" | head -1)
$ADB -s $S shell wm size; $ADB -s $S shell wm density
if [ -n "$KEEPLOG" ]; then $ADB -s $S logcat -c; $ADB -s $S logcat -b main,events -v threadtime -s $KEEPLOG > "$OUT/logcat.txt" 2>/dev/null < /dev/null & fi
while read -r c; do
  a=$(date +%s.%N); k=$(awk '/usage_usec/{print $2}' $G/cpu.stat)
  timeout -k 5 ${T:-90} $ADB -s $S shell am instrument -w -r -e class $c $R > "$OUT/$c.txt" 2>&1 < /dev/null; r=$?
  b=$(date +%s.%N); j=$(awk '/usage_usec/{print $2}' $G/cpu.stat); echo "$c $r $(awk "BEGIN{print $b-$a, ($j-$k)/1e6}")" >> "$OUT/classes.txt"
done < "$LIST"
mark tests
