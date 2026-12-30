// Streams of tracks and the devices that give them. A machine of tests has no camera and no microphone, as headless Chromium has
// none; tracks of a canvas or a video live, but nobody can look into them.
const { expose, refuse, makeTarget, listen, fireLater, fail, need } = library("shape.js");
const { Event, EventTarget, crypto } = window;

const states = new WeakMap();
const stateOf = (value) => {
  const state = states.get(value);
  if (!state) throw new TypeError("Illegal invocation");
  return state;
};

class MediaStreamTrack extends EventTarget {
  constructor() { refuse(new.target); }
  get kind() { return stateOf(this).kind; }
  get id() { return stateOf(this).id; }
  get label() { return stateOf(this).label; }
  get enabled() { return stateOf(this).enabled; }
  set enabled(value) { stateOf(this).enabled = !!value; }
  get muted() { return false; }
  get readyState() { return stateOf(this).isLive ? "live" : "ended"; }
  get contentHint() { return stateOf(this).hint; }
  set contentHint(value) {
    const hints = stateOf(this).kind === "audio" ? ["", "speech", "music"] : ["", "motion", "detail", "text"];
    if (hints.includes(`${value}`)) stateOf(this).hint = `${value}`;
  }
  applyConstraints() { return Promise.resolve(); }
  clone() { return track(stateOf(this)); }
  getCapabilities() { return {}; }
  getConstraints() { return {}; }
  getSettings() { return { deviceId: this.id }; }
  stop() { stateOf(this).isLive = false; }
}
listen(MediaStreamTrack, "mute", "unmute", "ended");

class CanvasCaptureMediaStreamTrack extends MediaStreamTrack {
  constructor() { refuse(new.target); }
  get canvas() { return stateOf(this).canvas; }
  requestFrame() {}
}

function track({ kind, label, canvas = null, enabled = true, isLive = true, hint = "" }) {
  const made = makeTarget(canvas ? CanvasCaptureMediaStreamTrack : MediaStreamTrack);
  states.set(made, { kind, label, canvas, enabled, isLive, hint, id: crypto.randomUUID() });
  return made;
}

class MediaStream extends EventTarget {
  constructor(given) {
    super();
    let tracks = [];
    if (given !== undefined) {
      if (states.get(given)?.tracks) tracks = [...states.get(given).tracks];
      else if (typeof given?.[Symbol.iterator] === "function") {
        tracks = [...given];
        for (const item of tracks) if (!states.get(item)?.kind) throw new TypeError("Failed to construct 'MediaStream': Failed to convert value to 'MediaStreamTrack'.");
      } else throw new TypeError("Failed to construct 'MediaStream': Overload resolution failed.");
    }
    states.set(this, { tracks: [...new Set(tracks)], id: crypto.randomUUID() });
  }
  get id() { return stateOf(this).id; }
  get active() { return stateOf(this).tracks.some((item) => states.get(item).isLive); }
  addTrack(item) {
    need("Failed to execute 'addTrack' on 'MediaStream': ", 1, arguments.length);
    if (!states.get(item)?.kind) throw new TypeError("Failed to execute 'addTrack' on 'MediaStream': parameter 1 is not of type 'MediaStreamTrack'.");
    const { tracks } = stateOf(this);
    if (!tracks.includes(item)) tracks.push(item);
  }
  clone() { return new MediaStream(stateOf(this).tracks.map((item) => item.clone())); }
  getAudioTracks() { return stateOf(this).tracks.filter((item) => item.kind === "audio"); }
  getTrackById(id) { return stateOf(this).tracks.find((item) => item.id === `${id}`) ?? null; }
  getTracks() { return [...stateOf(this).tracks]; }
  getVideoTracks() { return stateOf(this).tracks.filter((item) => item.kind === "video"); }
  removeTrack(item) {
    need("Failed to execute 'removeTrack' on 'MediaStream': ", 1, arguments.length);
    if (!states.get(item)?.kind) throw new TypeError("Failed to execute 'removeTrack' on 'MediaStream': parameter 1 is not of type 'MediaStreamTrack'.");
    const { tracks } = stateOf(this), at = tracks.indexOf(item);
    if (at >= 0) tracks.splice(at, 1);
  }
}
listen(MediaStream, "addtrack", "removetrack", "active", "inactive");

class MediaStreamTrackEvent extends Event {
  #track;
  constructor(type, init) {
    need("Failed to construct 'MediaStreamTrackEvent': ", 2, arguments.length);
    super(type, init);
    if (!states.get(init?.track)?.kind) throw new TypeError("Failed to construct 'MediaStreamTrackEvent': Failed to read the 'track' property from 'MediaStreamTrackEventInit': Required member is undefined.");
    this.#track = init.track;
  }
  get track() { return this.#track; }
}

// ---- devices ----------------------------------------------------------------------------------------------------------------

const constraints = ["aspectRatio", "autoGainControl", "brightness", "channelCount", "colorTemperature", "contrast", "deviceId", "displaySurface",
  "echoCancellation", "exposureCompensation", "exposureMode", "exposureTime", "facingMode", "focusDistance", "focusMode", "frameRate", "groupId",
  "height", "iso", "latency", "noiseSuppression", "pan", "pointsOfInterest", "resizeMode", "sampleRate", "sampleSize", "saturation", "sharpness",
  "suppressLocalAudioPlayback", "tilt", "torch", "voiceIsolation", "whiteBalanceMode", "width", "zoom", "restrictOwnAudio"];

class MediaDevices extends EventTarget {
  constructor() { refuse(new.target); }
  enumerateDevices() { return Promise.resolve([]); }
  getSupportedConstraints() { return Object.fromEntries(constraints.toSorted().map((name) => [name, true])); }
  async getUserMedia(given) {
    if (!given?.audio && !given?.video) throw new TypeError("Failed to execute 'getUserMedia' on 'MediaDevices': At least one of audio and video must be requested");
    throw fail("NotFoundError", "Requested device not found");
  }
  async getDisplayMedia() { throw fail("NotSupportedError", "Not supported"); }
}
listen(MediaDevices, "devicechange");

let devices;
const devicesOf = () => (devices ??= makeTarget(MediaDevices));

// ---- where streams come from ---------------------------------------------------------------------------------------

const captureCanvas = (canvas) => new MediaStream([track({ kind: "video", label: "", canvas })]);

function captureVideo(hasSound, hasPicture) {
  const tracks = [];
  if (hasSound) tracks.push(track({ kind: "audio", label: crypto.randomUUID() }));
  if (hasPicture) tracks.push(track({ kind: "video", label: crypto.randomUUID() }));
  return new MediaStream(tracks);
}

const soundStream = () => new MediaStream([track({ kind: "audio", label: "MediaStreamAudioDestinationNode" })]);
const isStream = (value) => !!states.get(value)?.tracks;

expose(MediaStreamTrack, CanvasCaptureMediaStreamTrack, MediaStream, MediaStreamTrackEvent, MediaDevices);
return { MediaStreamTrack, CanvasCaptureMediaStreamTrack, MediaStream, MediaStreamTrackEvent, MediaDevices, devicesOf, captureCanvas, captureVideo, soundStream, isStream };
