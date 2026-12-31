#!/bin/bash
# Makes a launch film: launch-video/make.sh SONG.mp3 OUT.mp4 [web|android|phone]
#   wants gcc, ffmpeg with libx264 and libwebp, node, and .suites/playwright-core with its Chromium. The song is not in the repository. The film "android" wants demucs too, see android-song.sh; "phone" has a song of its own, and wants THREE and OPENTYPE, see phone/render.mjs.
#   BROWSERS=8 how many share the frames; WORK=folder keeps the irises and the frames, and only what is missing is made again
set -eo pipefail; here=$(cd "$(dirname "$0")" && pwd); song=$(realpath "$1"); out=$(realpath -m "$2") film=${3:-web}
if [ -z "$WORK" ]; then WORK=$(mktemp -d /var/tmp/blinkrun-film.XXXX); trap 'rm -rf "$WORK"' EXIT; fi; mkdir -p "$WORK/irises"; frames=$WORK/$film
if [ $film = android ]; then [ -s "$WORK/android.wav" ] || "$here/android-song.sh" "$song" "$WORK/android.wav"; song=$WORK/android.wav; fi
if [ $film = phone ]; then node "$here/phone/render.mjs" "$frames" --browsers "${BROWSERS:-2}" --shots "${SHOTS:-64}"; else
gcc -O3 -march=native -ffast-math -fopenmp "$here/../site/art/iris.c" -o "$WORK/iris" -lm
for eye in glacier moss copper violet; do [ -s "$WORK/irises/$eye.webp" ] || "$WORK/iris" $eye 2800 | ffmpeg -v error -y -f image2pipe -c:v ppm -i - -c:v libwebp -quality 90 "$WORK/irises/$eye.webp"; done
[ -n "$(ls "$frames" 2> /dev/null)" ] || node "$here/render.mjs" "$frames" "$WORK/irises" --film $film --samples 4 --browsers "${BROWSERS:-4}"
fi
# The song as loud as the web plays it, -14 LUFS, and never above -1.5 dB.
read -r loud peak < <(ffmpeg -hide_banner -nostats -i "$song" -map 0:a -af ebur128=peak=true -f null - 2>&1 | awk '/Summary/ { s = 1 } s && /I:/ { i = $2 } s && /Peak:/ { p = $2 } END { print i, p }')
gain=$(awk -v i="$loud" -v p="$peak" 'BEGIN { g = -14 - i; if (p + g > -1.5) g = -1.5 - p; print g }')
long=$(ls "$frames" | grep -c 'jpg$' | awk '{ print $1 / 60 }')
ffmpeg -v error -y -framerate 60 -i "$frames/%05d.jpg" -i "$song" -map 0:v -map 1:a -map_metadata -1 -metadata title=blinkrun -t $long \
 -vf 'scale=in_range=pc:in_color_matrix=bt601:out_range=tv:out_color_matrix=bt709,format=yuv420p' -af "asetpts=PTS-STARTPTS,volume=${gain}dB,apad" \
 -c:v libx264 -preset slow -crf 17 -profile:v high -color_primaries bt709 -color_trc bt709 -colorspace bt709 -color_range tv -c:a aac -b:a 256k -movflags +faststart "$out"
echo "$out: the song went from $loud LUFS up by $gain dB"
