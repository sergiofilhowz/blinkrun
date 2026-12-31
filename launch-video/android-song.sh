#!/bin/bash
# The song for the Android film, out of the song of the first: launch-video/android-song.sh SONG.mp3 OUT.wav
#   wants ffmpeg and demucs, which takes the voice out of a song: DEMUCS="python -m demucs"
# Two lines are about browsers. "Heavy browser, crawling through" goes with its bar: 4 beats. Where the song said "Fifty-nine seconds", the same voice says "Already done",
# which it sings 52 beats earlier. The times are those of one take of the song.
set -eo pipefail; song=$(realpath "$1"); out=$(realpath -m "$2"); W=$(mktemp -d /var/tmp/blinkrun-song.XXXX); trap 'rm -rf "$W"' EXIT; cd "$W"
ffmpeg -v error -i "$song" -map 0:a -ar 44100 -c:a pcm_f32le song.wav
${DEMUCS:-demucs} --two-stems vocals -n htdemucs -d cpu --shifts 0 --float32 -o . song.wav > demucs.log 2>&1 || { tail -5 demucs.log; exit 1; }
CUT=10.665 BAR=$(awk 'BEGIN { print 240 / 130 }') LATER=$(awk 'BEGIN { print 52 * 60 / 130 }')
ffmpeg -v error -y -i song.wav -i htdemucs/song/vocals.wav -filter_complex "
 [1]asplit[v1][v2];
 [v1]atrim=49.6:51.16,asetpts=PTS-STARTPTS,afade=in:d=0.01,afade=out:st=1.55:d=0.01,volume=-1,adelay=49600:all=1[less];
 [v2]atrim=25.58:26.84,asetpts=PTS-STARTPTS,afade=in:d=0.01,afade=out:st=1.23:d=0.03,adelay=delays=$(awk -v l="$LATER" 'BEGIN { printf "%d", (25.58 + l) * 44100 }')S:all=1[done];
 [0][less][done]amix=inputs=3:normalize=0:duration=first,asplit[a][b];
 [a]atrim=end=$(awk -v c=$CUT 'BEGIN { print c + .006 }')[before]; [b]atrim=start=$(awk -v c=$CUT -v b="$BAR" 'BEGIN { print c + b - .006 }'),asetpts=PTS-STARTPTS[after];
 [before][after]acrossfade=d=0.012:c1=qsin:c2=qsin" -c:a pcm_f32le "$out"
