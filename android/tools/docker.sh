#!/bin/bash
# docker.sh [-e KEY VALUE]...: a device in an ordinary container, where bwrap may not run: no privileges, no KVM, no /dev from the host. MEM, CPUS: its limits.
# APP: the folder with the two APKs laid out, which `blinkrun android test` leaves in ~/.cache/blinkrun/android. SCREEN, LOCALE, FONT; T: seconds; ENVX="--setenv NAME VALUE ...": docs/REFERENCE.md
# seccomp.json refuses what Docker refuses by itself, but for userfaultfd: without it ART leaves all compiled code alone, the system's too.
# IMAGE: any with /bin/sh or none, nothing of it is used (busybox).
cd "$(dirname "$0")/.."; . tools/env.sh; O=$(ls -td "$H"/parts/* | head -1); B=$(<"$H/classes"); [ -f "$APP/tests/base.apk" ] || { sed -n '2,3s/^# //p' "$0"; exit 2; }
E=(); read -ra W <<< "$ENVX"; for ((i = 0; i + 2 < ${#W[@]}; i += 3)); do E+=(-e "${W[i+1]}=${W[i+2]}"); done      # --setenv NAME VALUE
exec timeout -k 5 ${T:-60} docker run --rm --init --network none --memory ${MEM:-512m} --memory-swap ${MEM:-512m} --cpus ${CPUS:-2} --user 0:0 --cap-drop ALL --security-opt no-new-privileges --security-opt seccomp="$PWD/tools/seccomp.json" \
 -v $H/root/system:/system:ro -v $H/root/apex:/apex:ro -v $H/root/product:/product:ro -v $O/libkovanatives.so:/vendor/lib64/egl/libGLES.so:ro -v $O/libkovanatives.so:/system/lib64/libaaudio.so:ro -v $H/linkerconfig:/linkerconfig:ro -v $H/properties:/props:ro --tmpfs /data:exec --tmpfs /storage/emulated/0 \
 -v "$(realpath "$APP")":/data/app:ro -v $O:/data/kova:ro -v $O:/kova:ro --tmpfs /data/user/0 --tmpfs /data/user_de/0 --tmpfs /data/dalvik-cache --tmpfs /data/local/tmp \
 -e PATH=/apex/com.android.art/bin:/system/bin -e ANDROID_ROOT=/system -e ANDROID_DATA=/data -e ANDROID_ART_ROOT=/apex/com.android.art -e ANDROID_I18N_ROOT=/apex/com.android.i18n \
 -e ANDROID_TZDATA_ROOT=/apex/com.android.tzdata -e ANDROID_STORAGE=/storage -e ANDROID_ASSETS=/system/app -e EXTERNAL_STORAGE=/storage/emulated/0 -e BOOTCLASSPATH=$B \
 -e DEX2OATBOOTCLASSPATH=$(cut -d: -f1-14 <<<$B) -e KOVA_ALONE=1 -e KOVA_CLOCK=jump ${SCREEN:+-e KOVA_SCREEN=$SCREEN} ${LOCALE:+-e KOVA_LOCALE=$LOCALE} ${FONT:+-e KOVA_FONT=$FONT} "${E[@]}" \
 --entrypoint /system/bin/sh ${IMAGE:-busybox:latest} -c 'cp /props /dev/__properties__ && chmod 644 /dev/__properties__ && LD_PRELOAD=/data/kova/libkovashim.so exec "$@"' _ \
 /system/bin/app_process64 -Djava.class.path=/data/kova/device.jar /system/bin kova.Device /data/app/app/base.apk /data/app/tests/base.apk "$@"
