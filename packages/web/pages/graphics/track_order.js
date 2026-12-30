// When a `<track>` loads, what it says meanwhile, and events of lists that are asked for late.
(async () => {
  const out = {};
  const file = (text) => URL.createObjectURL(new Blob([text], { type: "text/vtt" }));
  const good = file("WEBVTT\n\n00:00.000 --> 00:01.000\na\n\n00:02.000 --> 00:03.000\nb");
  const other = file("WEBVTT\n\n00:00.000 --> 00:01.000\nc");
  const bad = file("nothing");
  const until = (target, ...kinds) => new Promise((done) => kinds.forEach((kind) => target.addEventListener(kind, done, { once: true })));
  const rest = (ms = 60) => new Promise((done) => setTimeout(done, ms));
  const make = (src, mode) => {
    const video = document.createElement("video");
    const track = document.createElement("track");
    const log = [];
    for (const kind of ["load", "error"]) track.addEventListener(kind, () => log.push(kind + track.readyState + ":" + (track.track.cues ? track.track.cues.length : "-")));
    video.append(track);
    if (src !== undefined) track.src = src;
    if (mode) track.track.mode = mode;
    return { video, track, log };
  };
  const count = (track) => (track.track.cues ? track.track.cues.length : null);

  {
    const { track, log } = make(good, "hidden");
    const said = [track.readyState, count(track)];
    await Promise.resolve();
    said.push(track.readyState);
    await until(track, "load");
    said.push(track.readyState, count(track));
    track.src = other;
    said.push(track.readyState, count(track));
    await until(track, "load");
    said.push(track.readyState, count(track), track.track.cues[0].text);
    track.src = other;
    said.push(track.readyState, count(track));
    await rest();
    said.push(track.readyState, count(track));
    track.src = bad;
    said.push(track.readyState, count(track));
    await until(track, "error");
    said.push(track.readyState, count(track));
    track.src = good;
    await until(track, "load");
    said.push(track.readyState, count(track));
    track.removeAttribute("src");
    said.push(track.readyState, count(track));
    await rest();
    said.push(track.readyState, count(track));
    out.again = [said, log];
  }
  {
    const { track, log } = make(good, "hidden");
    track.src = other;
    await rest();
    out.twice = [log.slice(), count(track)];
  }
  {
    const { track, log } = make(good);
    await rest();
    const said = [track.readyState, log.slice()];
    track.track.mode = "showing";
    said.push(track.readyState);
    track.track.mode = "disabled";
    await rest();
    said.push(track.readyState, log.slice(), count(track));
    track.track.mode = "hidden";
    await rest();
    said.push(track.readyState, log.slice(), count(track));
    track.track.mode = "disabled";
    said.push(track.readyState, track.track.cues);
    track.track.mode = "hidden";
    await rest();
    said.push(track.readyState, log.slice(), count(track));
    out.modes = said;
  }
  for (const [name, src] of [["none", undefined], ["empty", ""], ["blank", "  "], ["broken", "http://["], ["missing", "/no/such.vtt"]]) {
    const { track, log } = make(src, "hidden");
    const said = [track.readyState];
    await rest(120);
    out["src " + name] = [said, track.readyState, log.slice()];
  }
  {
    const track = document.createElement("track");
    const log = [];
    track.onload = () => log.push("load");
    track.track.mode = "hidden";
    track.src = good;
    await rest();
    const said = [track.readyState, log.slice()];
    const video = document.createElement("video");
    video.append(track);
    said.push(track.readyState);
    await rest();
    said.push(track.readyState, log.slice());
    track.remove();
    said.push(track.readyState, count(track));
    video.append(track);
    await rest();
    said.push(track.readyState, log.slice());
    out.alone = said;
  }
  {
    const { track, log } = make(good, "hidden");
    track.remove();
    await rest();
    out.gone = [track.readyState, log.slice()];
  }
  {
    const { track } = make(good, "hidden");
    await until(track, "load");
    const copy = track.cloneNode();
    out.copy = [copy.readyState, copy.track.mode, count(copy), copy.src === good];
  }
  {
    const video = document.createElement("video");
    const log = [];
    const added = video.addTextTrack("captions", "a", "en");
    added.mode = "showing";
    const child = document.createElement("track");
    video.append(child);
    for (const kind of ["addtrack", "change", "removetrack"]) {
      video.textTracks["on" + kind] = (event) => log.push([event.type, event.constructor.name, event.track === undefined ? "-" : event.track === added ? "added" : event.track === child.track ? "child" : "?", event.bubbles, event.cancelable, event.isTrusted]);
    }
    await rest();
    out.late = log.splice(0);
    added.mode = "hidden";
    added.mode = "disabled";
    child.track.mode = "hidden";
    await rest();
    out.changes = log.splice(0);
    child.remove();
    video.textTracks.onremovetrack = (event) => log.push([event.type, event.track === child.track]);
    await rest();
    out.removed = log.splice(0);
  }
  {
    const event = new TrackEvent("x");
    const track = document.createElement("video").addTextTrack("captions");
    const say = (make) => {
      try {
        return String(make());
      } catch (error) {
        return error.name + ": " + error.message;
      }
    };
    out.events = [
      event.track,
      new TrackEvent("x", { track }).track === track,
      new TrackEvent("x", { track: null }).track,
      say(() => new TrackEvent("x", { track: undefined }).track),
      say(() => new TrackEvent("x", { track: {} }).track),
      say(() => new TrackEvent("x", { track: 5 }).track),
    ];
  }
  return out;
})()
