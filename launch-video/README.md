# The launch films

Three films, 1920×1080 at 60 frames a second. Two are cut to the song "Blink Run": one about Playwright, 60 seconds, and one about Android, 58. The third, [Lose the Phone](phone), is about Android too, in 3D, 53 seconds, and has a song of its own. The songs are not in the repository.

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

## Lose the Phone

To test an app, an emulator starts a whole phone. The film takes that phone apart until only the app is left.

```
npm install --prefix FOLDER three@0.188.0 opentype.js@1.3.4
export THREE=FOLDER/node_modules/three OPENTYPE=FOLDER/node_modules/opentype.js
launch-video/make.sh SONG.mp3 blinkrun-lose-the-phone.mp4 phone                  # SHOTS=64 how many make a frame; WORK=folder goes on where it stopped
node launch-video/phone/render.mjs FOLDER --at 1.2,14,41.1 --shots 16            # only the frames of these seconds, to look at
node launch-video/phone/render.mjs FOLDER --every 6 --shots 3                    # the whole film, ten frames a second and rough
```

- [phone/film.js](phone/film.js) is the film. `pose(t)` puts everything where it is at the second `t` and says where the camera is; it depends on nothing else, and the camera never cuts. [phone/stage.js](phone/stage.js) is the studio: the wall, the light, the camera, the letters, the clocks.
- A frame is the mean of many shots, each with the light, the lens and the instant moved a little. That gives the soft shadows, the focus and the blur of what moves.
- It wants a graphics card: with one, a frame of 48 shots takes about an eighth of a second, and without one, seconds. `CHROME` can name a script that starts Chromium where it sees only the card you want.
- The seconds in `film.js` are those of one take of the song.
