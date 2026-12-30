(async () => {
  const out = {};
  const names = ['loadstart', 'durationchange', 'loadedmetadata', 'loadeddata', 'canplay', 'canplaythrough', 'progress', 'suspend', 'abort', 'error', 'emptied', 'play', 'playing', 'pause', 'waiting', 'seeking', 'seeked', 'timeupdate', 'ended', 'volumechange', 'ratechange', 'resize'];
  const later = (ms) => new Promise((r) => setTimeout(r, ms));
  const state = (v) => `r${v.readyState}${v.paused ? 'P' : ''}${v.ended ? 'E' : ''}${v.seeking ? 'S' : ''}`;
  const heard = (v, n) => new Promise((r) => v.addEventListener(n, r, { once: true }));
  const url = URL.createObjectURL(await (await fetch('v.webm')).blob());
  // `timeupdate` that tells of time that went on is left out: how many come depends on the machine.
  const make = async (ready = true) => {
    const v = document.createElement('video'); v.log = [];
    for (const n of names) v.addEventListener(n, () => v.log.push(`${n} ${state(v)}`));
    if (ready) { v.src = url; await heard(v, 'canplaythrough'); await later(30); v.log = []; } return v;
  };
  const refused = (e) => `${e.name}: ${e.message}`;
  const quiet = (v) => v.log.map(String).filter((l, i, all) => !(l.startsWith('timeupdate r4') && !/^(seeking|waiting|canplay|timeupdate r1)/.test(all[i - 1] ?? '') && !/^(pause|seeked|ended)/.test(all[i + 1] ?? ''))).join();
  let v = await make(); v.play().then(() => v.log.push('PLAYED')); v.log.push(state(v)); await later(600); const at = v.currentTime; v.pause(); v.log.push(state(v)); await later(50);
  out.play = [quiet(v), at > 0.3 && at < 0.9, v.currentTime >= at, v.played.length, v.played.start(0)]; const stands = v.currentTime; await later(100); out.stands = v.currentTime === stands;
  v = await make(); v.currentTime = 1; v.log.push(state(v), v.currentTime); await heard(v, 'canplaythrough'); out.seek = v.log.join();
  v = await make(); v.currentTime = 1; v.currentTime = 1.5; v.log.push(v.currentTime); await heard(v, 'canplaythrough'); out.seek_twice = v.log.join();
  v = await make(); v.currentTime = 100; v.log.push(v.currentTime.toFixed(2)); await heard(v, 'canplaythrough'); out.seek_far = v.log.join(); v.log = []; v.currentTime = -5; v.log.push(v.currentTime); await heard(v, 'canplaythrough'); out.seek_before = v.log.join();
  v = await make(); v.currentTime = 1.8; await heard(v, 'canplaythrough'); v.log = []; v.play(); await heard(v, 'ended'); await later(30); out.ended = [quiet(v), v.currentTime, state(v)];
  v.log = []; v.play().then(() => v.log.push('PLAYED')); v.log.push(state(v), v.currentTime); await later(100); out.replay = quiet(v); v.pause();
  v = await make(); v.loop = true; v.currentTime = 1.8; await heard(v, 'canplaythrough'); v.log = []; v.play(); await heard(v, 'seeked'); await later(30); out.loop = quiet(v); v.pause(); await later(30); out.loop_ended = v.ended;
  v = await make(); v.play(); await later(100); v.log = []; v.currentTime = 1; await heard(v, 'canplaythrough'); out.seek_playing = v.log.join(); v.pause();
  v = await make(); const p = v.play(); v.pause(); out.play_pause = [await p.then(() => 'ok', refused), v.log.join()]; await later(30); out.play_pause_after = v.log.join();
  v = await make(false); v.src = url; const p2 = v.play(); v.pause(); out.interrupted = await p2.then(() => 'ok', refused); await heard(v, 'canplaythrough');
  v = await make(false); v.src = url; const p3 = v.play(); v.load(); out.reloaded = [await p3.then(() => 'ok', refused), state(v)];
  v = await make(false); v.src = url; const p4 = v.play(); v.log.push(state(v)); out.at_once = await p4.then(() => 'ok ' + state(v), refused); v.pause();
  v = await make(false); const p5 = v.play(); v.log.push(state(v)); await later(50); v.log.push(state(v)); v.src = url; out.no_source = [await p5.then(() => 'ok', refused), quiet(v)]; v.pause();
  v = await make(false); v.src = 'nofile'; out.bad = [await v.play().catch(refused), v.log.join(), await v.play().catch(refused)];
  v = await make(); v.play(); v.play(); const n = await Promise.all([v.play(), v.play()]); out.many = [v.log.join(), n]; v.pause(); v.pause();
  v = await make(); v.volume = 1; v.muted = false; v.volume = 0.5; v.volume = 0.5; v.muted = true; v.playbackRate = 1; v.playbackRate = 2; v.defaultPlaybackRate = 1.5; await later(30); out.sets = [v.log.join(), v.volume, v.muted, v.playbackRate, v.defaultPlaybackRate, v.outerHTML.includes('muted')];
  const errors = {}; for (const f of [() => (v.volume = 2), () => (v.volume = -1), () => (v.volume = NaN), () => (v.playbackRate = 100), () => (v.playbackRate = -1), () => (v.playbackRate = 0.01), () => (v.currentTime = NaN), () => v.buffered.start(4), () => v.buffered.end(1), () => v.played.end(0), () => v.fastSeek(1), () => (v.srcObject = {}), () => v.canPlayType()]) { try { errors[f] = String(f()); } catch (e) { errors[f] = refused(e); } } out.errors = errors;
  v = await make(); v.play(); await later(50); v.log = []; v.load(); v.log.push(state(v)); await heard(v, 'canplaythrough'); out.load_playing = v.log.map((l) => l.replace(/ r\d/, '')).join();
  v = await make(false); v.src = url; v.currentTime = 1; v.log.push(v.currentTime); await heard(v, 'canplaythrough'); await later(30); out.early = [v.currentTime, state(v)];
  v = await make(false); v.autoplay = true; document.body.append(v); v.src = url; await heard(v, 'canplaythrough'); out.autoplay = v.log.map((l) => l.split(' ')[0]).join(); v.log = []; v.remove(); v.log.push(state(v)); await later(50); out.leaves = v.log.join();
  v = await make(false); v.autoplay = true; v.src = url; await heard(v, 'canplaythrough'); await later(30); out.outside = state(v); v.log = []; document.body.append(v); v.log.push(state(v)); await later(50); out.enters = quiet(v); v.pause(); v.remove();
  v = await make(); v.playbackRate = 0; v.play(); await later(300); out.stopped = [v.log.join(), v.currentTime]; v.log = []; v.playbackRate = 1; await later(100); out.moves = v.currentTime > 0; v.pause();
  v = await make(); v.playbackRate = 4; v.play(); await later(300); const t = v.currentTime; out.fast = t > 0.8 && t < 2.1; v.pause();
  for (const muted of [true, false]) for (const inside of [true, false]) { v = await make(false); v.muted = muted; v.autoplay = true; if (inside) document.body.append(v); v.src = url; await later(300); (out.auto ??= []).push(v.paused); v.pause(); v.remove(); }
  v = await make(false); v.muted = true; v.autoplay = true; const tall = document.createElement('div'); tall.style.height = '5000px'; document.body.append(tall, v); v.src = url; await later(300); out.watched = [v.paused]; v.scrollIntoView(); await later(200); out.watched.push(v.paused); scrollTo(0, 0); await later(200); out.watched.push(v.paused); v.style.display = 'none'; v.load(); await later(300); out.watched.push(v.paused); v.remove(); tall.remove();
  v = await make(); const c = document.createElement('canvas').getContext('2d'); c.drawImage(v, 0, 0); out.drawn = [c.getImageData(1, 1, 1, 1).data[3], c.getImageData(63, 47, 1, 1).data[3], c.getImageData(64, 48, 1, 1).data[3]];
  const b = await (async () => createImageBitmap(v))().catch(refused); v.currentTime = 1; await heard(v, 'seeked'); c.drawImage(v, 0, 0); out.drawn_after = [c.getImageData(1, 1, 1, 1).data[3], c.getImageData(63, 47, 1, 1).data[3], c.getImageData(64, 48, 1, 1).data[3]]; const b2 = await createImageBitmap(v); out.bitmap_after = [b2.width, b2.height]; out.bitmap = [b.width, b.height, String(b)]; const e = document.createElement('video'); c.clearRect(0, 0, 300, 150); c.drawImage(e, 0, 0); out.nothing = c.getImageData(1, 1, 1, 1).data[3]; out.no_bitmap = await (async () => createImageBitmap(e))().then(() => 'ok', refused);
  return out;
})()
