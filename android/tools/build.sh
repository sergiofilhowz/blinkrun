#!/bin/bash
# build.sh: makes the parts of the device that the program carries, packages/android/device, after a change in host/, shim/ or examples/hello.
# They are in git, so that `kova build` needs no JDK, NDK or SDK. This does: a JDK 17, an NDK r27, platform 36, build tools 36, python3; and `blinkrun android setup` once.
# After it: kova build --release, blinkrun android setup (it tries the small app), and the suite of an app twice (tools/same.py).
set -e
cd "$(dirname "$0")/.."; . tools/env.sh; O=$PWD/out; TO=$(cd .. && pwd)/packages/android/device; mkdir -p "$O"
need() { [ -e "$1" ] || { echo "missing: $2" >&2; exit 1; }; }
need "$J/javac" "a JDK, 17 or later (JAVA_HOME)"; need "$CC" "an NDK, r27 or later, in $SDK"; need "$BT/lib/d8.jar" "build tools 36 in $SDK"; need "$SDK/platforms/android-36/android.jar" "platform 36 in $SDK"
need "$H/ready" "the system in $H: blinkrun android setup"
# What the host compiles against: the system's own classes, hidden members included
[ -f "$O/stubs.jar" ] || python3 -I tools/stubs.py "$O/stubs.jar" "$H/root/system/framework/framework.jar" "$H/root/apex/com.android.art/javalib/core-libart.jar" "$H/root/apex/com.android.permission/javalib/framework-permission-s.jar" "$H/root/apex/com.android.tethering/javalib/framework-connectivity.jar"
# initial-exec: a thread variable asked for in the ordinary way takes a lock the first time, and that lock is a futex, which is us
"$CC" -O2 -Wall -shared -fPIC -ftls-model=initial-exec -o "$TO/libkovashim.so" shim/binder.c shim/clock.c shim/crash.c shim/stack.c shim/pages.c -ldl & A=$!; "$CC" -O2 -Wall -shared -fPIC -o "$TO/libkovanatives.so" shim/natives.c shim/gles.c shim/aaudio.c & B=$!
rm -rf "$O/classes" "$O/device.jar"; mkdir -p "$O/classes"
"$J/javac" -nowarn -Xlint:none -source 17 -target 17 -proc:none -cp "$O/stubs.jar" -d "$O/classes" host/src/kova/*.java > "$O/javac.txt" 2>&1 || { grep -A2 error "$O/javac.txt"; exit 1; }
"$J/java" -cp "$BT/lib/d8.jar" com.android.tools.r8.D8 --release --min-api 36 --classpath "$O/stubs.jar" --lib "$SDK/platforms/android-36/android.jar" --output "$O/device.jar" $(find "$O/classes" -name '*.class' | sort)
cp "$O/device.jar" "$TO/"; wait $A; wait $B
# The small app that `blinkrun android setup` tries. Its signature is new each time, so it is made only when it changed
old=$(grep examples/hello "$TO/SOURCES" 2> /dev/null || true); new=$(cd .. && find android/examples/hello -type f | sort | xargs sha256sum)
if [ "$old" != "$new" ] || [ ! -f "$TO/hello-tests.apk" ]; then
  P=$SDK/platforms/android-36; CP=$P/android.jar:$P/optional/android.test.base.jar:$P/optional/android.test.runner.jar; W=$O/hello; rm -rf "$W"; mkdir -p "$W"
  "$J/keytool" -genkeypair -keystore "$W/key" -storepass android -keypass android -alias k -keyalg EC -dname CN=hello -validity 9999 2> /dev/null
  apk() { mkdir -p "$W/$1.classes" "$W/$1.dex"; "$BT/aapt2" link -I "$P/android.jar" --manifest "examples/hello/$1/AndroidManifest.xml" -o "$W/$1.apk"
    "$J/javac" -nowarn -Xlint:none -source 17 -target 17 -cp "$CP$2" -d "$W/$1.classes" examples/hello/$1/*.java 2> "$W/$1.javac.txt" || { cat "$W/$1.javac.txt"; exit 1; }
    "$J/java" -cp "$BT/lib/d8.jar" com.android.tools.r8.D8 --min-api 26 --lib "$P/android.jar" --classpath "$P/optional/android.test.base.jar" ${2:+--classpath "${2#:}"} --output "$W/$1.dex" $(find "$W/$1.classes" -name '*.class' | sort)
    (cd "$W/$1.dex"; python3 -I -c "import sys,zipfile; zipfile.ZipFile(sys.argv[1],'a').write('classes.dex')" "$W/$1.apk"); PATH=$J:$PATH "$BT/apksigner" sign --v4-signing-enabled false --ks "$W/key" --ks-pass pass:android "$W/$1.apk"; cp "$W/$1.apk" "$TO/hello-$1.apk"; }
  apk app; apk tests ":$W/app.classes"
fi
# What they were made of: a test of packages/android says when the sources went on without them
(cd .. && find android/host android/shim android/examples/hello -type f | sort | xargs sha256sum) > "$TO/SOURCES"
ls -l "$TO" | awk 'NR > 1 {print $5, $9}'
