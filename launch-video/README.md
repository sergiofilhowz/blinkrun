# The launch film

60 seconds, 1920×1080 at 60 frames a second, cut to the song "Blink Run". The song is not in the repository.

```
launch-video/make.sh SONG.mp3 blinkrun.mp4          # BROWSERS=8 when the machine is free; WORK=folder keeps the frames
node launch-video/render.mjs FOLDER IRISES --at 8.3,43.6,50.9    # only the frames of these seconds, to look at
```

To watch it while you change it, serve the repository (`python3 -m http.server`) and open `launch-video/index.html?song=/address/of/the/song.mp3`.

- [film.js](film.js) is the film: `draw(g, t)` paints the second `t` on a canvas and depends on nothing else. Scenes are in the order of the song, with the second at which each word is sung.
- The song has 130 beats a minute, the first at 1.875 s; `B(n)` is the second of beat `n`. Another take of the song has other times: hear it again before you change it.
- Grey is Playwright with Chromium, colour is blinkrun, and the lids close where the song says "blink".
- Every number is on the [landing page](../site/index.html), measured on December 28, 2026. When one changes there, change it here too.
