(async () => {
  const out = {};
  const names = ['loadstart', 'durationchange', 'loadedmetadata', 'loadeddata', 'canplay', 'canplaythrough', 'progress', 'suspend', 'stalled', 'abort', 'error', 'emptied', 'play', 'playing', 'pause', 'waiting', 'seeking', 'seeked', 'timeupdate', 'ended', 'volumechange', 'ratechange', 'resize'];
  const later = (ms) => new Promise((r) => setTimeout(r, ms));
  const state = (v) => `n${v.networkState}${v.paused ? 'P' : ''}${v.error ? ' ' + v.error.code + v.error.message : ''}`;
  const ranges = (r) => [...Array(r.length)].map((_, i) => [r.start(i), +r.end(i).toFixed(3)]);
  // The state is not in the lines of events: how far Chromium is when it tells of one depends on its threads.
  const make = (tag = 'video') => { const v = document.createElement(tag); v.log = []; for (const n of names) v.addEventListener(n, () => v.log.push(n)); return v; };
  const url = URL.createObjectURL(await (await fetch('v.webm')).blob());
  let v;
  for (const [tag, file] of [['video', 'v.webm'], ['video', 'v.mp4'], ['audio', 'a.wav'], ['audio', 'a.mp3'], ['audio', 'a.flac'], ['audio', 'a.m4a'], ['video', 'a.wav'], ['audio', 'v.webm'], ['video', 'junk.webm'], ['video', 'card.png']]) {
    v = make(tag); v.src = file; v.log.push(state(v)); await later(200);
    out[`${tag} ${file}`] = [v.log.join(), state(v), v.readyState, String(v.duration), v.videoWidth, v.videoHeight, ranges(v.seekable), ranges(v.played), v.currentSrc];
  }
  v = make(); v.src = url; v.log.push(state(v)); await later(200); out.blob = [v.log.join(), state(v), v.readyState, v.duration, ranges(v.seekable), ranges(v.buffered), v.currentSrc === url];
  v = make(); v.load(); v.log.push(state(v)); await later(50); out.empty_load = [v.log.join(), state(v)];
  v = make(); v.src = ''; await later(50); out.empty_src = [v.log.join(), state(v), v.currentSrc, v.src === location.href];
  v = make(); v.src = 'http://['; await later(50); out.invalid = [v.log.join(), state(v), v.currentSrc];
  v = make(); v.src = 'nofile.webm'; await later(100); out.missing = [v.log.join(), state(v)]; v.log = []; v.src = url; await later(200); out.recovers = [v.log.join(), state(v), v.error];
  v = make(); v.preload = 'none'; v.src = 'v.webm?1'; await later(100); out.none = [v.log.join(), state(v), v.readyState, v.currentSrc];
  v = make(); v.src = url; await later(200); v.log = []; v.load(); v.log.push(state(v), v.readyState, String(v.duration)); await later(200); out.again = v.log.join();
  v = make(); v.src = url; await later(200); v.log = []; v.removeAttribute('src'); v.log.push(state(v), v.currentSrc === url); await later(50); v.load(); v.log.push(state(v)); await later(50); out.removed = [v.log.join(), state(v), v.currentSrc === url, v.videoWidth];
  v = make(); v.src = url; await later(200); v.log = []; v.src = 'junk.webm'; await later(200); out.replaced = [v.log.join(), state(v)];
  v = make(); v.innerHTML = '<source src="nofile.webm"><source src="v.webm" type="video/quicktime"><source src="junk.webm"><source src="v.webm" type="video/webm">';
  for (const s of v.children) s.addEventListener('error', () => v.log.push('SOURCE ' + s.getAttribute('src'))); v.log.push(state(v)); await later(300);
  out.sources = [v.log.filter((n) => n !== 'progress' && n !== 'suspend').join(), state(v), v.currentSrc];
  v = make(); v.innerHTML = '<source src="nofile.webm">'; await later(100); v.log.push(state(v)); v.insertAdjacentHTML('beforeend', `<source src="${url}">`); await later(100); out.source_later = [v.log.join(), state(v)];
  v = make(); v.append(document.createElement('source')); v.log.push(state(v)); await later(50); out.source_empty = [v.log.join(), state(v)];
  v = make(); v.innerHTML = '<p>x'; out.no_source = state(v);
  const box = () => { const r = v.getBoundingClientRect(); return [r.width, r.height]; };
  v = make(); document.body.append(v); const sizes = [box()]; v.poster = 'card.png'; await later(100); sizes.push(box()); v.src = url; await later(200); sizes.push(box()); v.currentTime = 1; await later(100); sizes.push(box());
  v.load(); await later(200); sizes.push(box()); v.removeAttribute('poster'); await later(50); sizes.push(box()); v.controls = true; sizes.push(box()); v.src = 'nofile'; await later(100); sizes.push(box()); v.width = 100; sizes.push(box()); v.remove(); out.boxes = sizes;
  v = make('audio'); document.body.append(v); out.audio_box = [box(), getComputedStyle(v).display]; v.controls = true; out.audio_controls = [box(), getComputedStyle(v).display]; v.remove();
  v = make(); out.defaults = ['autoplay', 'loop', 'controls', 'muted', 'defaultMuted', 'volume', 'playbackRate', 'defaultPlaybackRate', 'preservesPitch', 'preload', 'crossOrigin', 'currentSrc', 'networkState', 'readyState', 'duration', 'width', 'height', 'videoWidth', 'videoHeight', 'playsInline', 'srcObject', 'error', 'ended', 'seeking', 'currentTime', 'paused', 'poster', 'src'].map((k) => k + '=' + v[k]).join();
  const a = new Audio('a.wav'); out.Audio = [a.outerHTML, a.preload, a.src, a instanceof HTMLAudioElement, new Audio().outerHTML]; try { Audio('x'); } catch (e) { out.Audio_call = String(e); }
  const w = document.createElement('div'); w.innerHTML = `<video muted src="${url}">`; const q = w.firstChild; out.parsed = [state(q), q.muted, q.defaultMuted]; await later(100); out.parsed_later = [state(q), q.readyState]; const c = q.cloneNode(); out.cloned = [c.muted, state(c), c.readyState];
  v = make(); v.setAttribute('muted', ''); out.attribute = [v.muted, v.defaultMuted]; v.muted = true; out.muted = [v.outerHTML];
  out.can = ['video/webm', 'video/mp4', 'video/ogg', 'audio/ogg', 'audio/mpeg', 'audio/mp3', 'audio/wav', 'audio/x-wav', 'audio/wave', 'audio/flac', 'audio/x-flac', 'audio/aac', 'audio/mp4', 'audio/x-m4a', 'audio/webm', 'video/quicktime', 'video/x-matroska', 'video/3gpp', 'application/x-mpegURL', 'application/vnd.apple.mpegurl', 'application/ogg', 'text/plain', '', 'video/webm; codecs="vp8"', 'video/webm; codecs="vp8, vorbis"', 'video/webm; codecs="vp9"', 'video/webm; codecs="vp9,opus"', 'video/webm; codecs="vp09.00.10.08"', 'video/webm; codecs="av01.0.04M.08"', 'video/webm; codecs="avc1"', 'video/mp4; codecs="avc1.42E01E"', 'video/mp4; codecs="avc1.42E01E, mp4a.40.2"', 'video/mp4; codecs="avc1"', 'video/mp4; codecs="hvc1.1.6.L93.B0"', 'video/mp4; codecs="hev1"', 'video/mp4; codecs="av01.0.05M.08"', 'video/mp4; codecs="vp09.00.10.08"', 'video/mp4; codecs="mp4a.40.5"', 'audio/mp4; codecs="mp4a.40.2"', 'audio/mp4; codecs="mp4a"', 'audio/mp4; codecs="ac-3"', 'audio/mp4; codecs="flac"', 'audio/mp4; codecs="opus"', 'audio/ogg; codecs="vorbis"', 'audio/ogg; codecs="opus"', 'audio/ogg; codecs="flac"', 'audio/ogg; codecs=vorbis', 'video/ogg; codecs="theora"', 'audio/wav; codecs="1"', 'audio/mpeg; codecs="mp3"', 'video/webm; codecs="bogus"', 'VIDEO/WEBM', 'video/mp4;', 'video/mp4; codecs=""'].map((t) => `${t}=${v.canPlayType(t)}`).join('; ');
  v = make(); v.src = 'nofile'; await later(100); out.error = [v.error === v.error, v.error instanceof MediaError, String(v.error), v.buffered === v.buffered, v.error.MEDIA_ERR_DECODE];
  return out;
})()
