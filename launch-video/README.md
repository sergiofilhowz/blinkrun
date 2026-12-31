# The launch films

Two films, 1920×1080 at 60 frames a second, cut to the song "Blink Run": one about Playwright, 60 seconds, and one about Android, 58. The song is not in the repository.

```
launch-video/make.sh SONG.mp3 blinkrun.mp4                 # BROWSERS=8 when the machine is free; WORK=folder keeps the frames
launch-video/make.sh SONG.mp3 blinkrun-android.mp4 android # DEMUCS="python -m demucs" says where demucs is
node launch-video/render.mjs FOLDER IRISES --film android --at 8.3,43.6,50.9    # only the frames of these seconds, to look at
```

To watch one while you change it, serve the repository (`python3 -m http.server`) and open `launch-video/index.html?film=android&song=/address/of/the/song`.

- [web.js](web.js) and [android.js](android.js) are the films: what each says, in the order of the song. [kit.js](kit.js) has the drawing and the scenes they share. `draw(g, t)` paints the second `t` on a canvas and depends on nothing else.
- The song has 130 beats a minute, the first at 1.875 s; `B(n)` is the second of beat `n`. Another take of the song has other times: hear it again before you change it.
- Two lines of the song are about browsers. [android-song.sh](android-song.sh) takes them out, one with its bar, so `android.js` skips that bar: its scenes keep the seconds of the whole song.
- Grey is the way it was (Playwright with Chromium, or the emulator), colour is blinkrun, and the lids close where the song says "blink".
- Every number is on the [landing page](../site/index.html) or in [android/README.md](../android/README.md), measured on December 28, 2026. When one changes there, change it here too.
