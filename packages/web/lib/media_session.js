// What stands around a media element: the session of the page, players elsewhere, picture in picture, the counts of frames.
const { expose, refuse, makeTarget, listen, fire, fail, need, double, choice } = library("shape.js");
const { Event, EventTarget, URL, performance, document } = window;
const { freeze } = Object;

// ---- the session ---------------------------------------------------------------------------------------------------------------

const artworks = new WeakMap();
const OURS = Symbol();

function artwork(place, given) {
  if (given === undefined) return freeze([]);
  if (typeof given?.[Symbol.iterator] !== "function") throw new TypeError(`${place}The provided value cannot be converted to a sequence.`);
  return freeze([...given].map((image) => {
    if (image?.src === undefined) throw new TypeError(`${place}Failed to read the 'src' property from 'MediaImage': Required member is undefined.`);
    let src;
    try { src = new URL(`${image.src}`, document.baseURI).href; } catch { throw new TypeError(`Failed to construct 'MediaMetadata': '${image.src}' can't be resolved to a valid URL.`); }
    return freeze({ sizes: `${image.sizes ?? ""}`, src, type: `${image.type ?? ""}` });
  }));
}

class MediaMetadata {
  #texts;
  #chapters;
  constructor(init) {
    const text = (name) => (init?.[name] === undefined ? "" : `${init[name]}`);
    this.#texts = { title: text("title"), artist: text("artist"), album: text("album") };
    artworks.set(this, artwork("Failed to construct 'MediaMetadata': Failed to read the 'artwork' property from 'MediaMetadataInit': ", init?.artwork));
    this.#chapters = freeze([]);
  }
  get title() { return this.#texts.title; }
  set title(value) { this.#texts.title = `${value}`; }
  get artist() { return this.#texts.artist; }
  set artist(value) { this.#texts.artist = `${value}`; }
  get album() { return this.#texts.album; }
  set album(value) { this.#texts.album = `${value}`; }
  get artwork() { return artworks.get(this); }
  set artwork(value) { artworks.set(this, artwork("Failed to set the 'artwork' property on 'MediaMetadata': ", value)); }
  get chapterInfo() { return this.#chapters; }
}

const ACTIONS = ["play", "pause", "seekbackward", "seekforward", "previoustrack", "nexttrack", "skipad", "stop", "seekto", "togglemicrophone",
  "togglecamera", "hangup", "previousslide", "nextslide", "enterpictureinpicture", "voiceactivity"];

class MediaSession {
  #metadata = null;
  #state = "none";
  // Nothing outside of the page asks for them.
  #actions = new Map();
  constructor(ours) { if (ours !== OURS) refuse(new.target); }
  get metadata() { return this.#metadata; }
  set metadata(value) {
    if (value !== null && value !== undefined && !artworks.has(value)) throw new TypeError("Failed to set the 'metadata' property on 'MediaSession': Failed to convert value to 'MediaMetadata'.");
    this.#metadata = value ?? null;
  }
  get playbackState() { return this.#state; }
  set playbackState(value) { if (["none", "paused", "playing"].includes(`${value}`)) this.#state = `${value}`; }
  setActionHandler(action, handler) {
    const place = "Failed to execute 'setActionHandler' on 'MediaSession': ";
    need(place, 2, arguments.length);
    const name = choice(place, "MediaSessionAction", ACTIONS, action);
    if (handler === null || handler === undefined) this.#actions.delete(name);
    else if (typeof handler === "function") this.#actions.set(name, handler);
    else throw new TypeError(`${place}parameter 2 is not of type 'Function'.`);
  }
  setCameraActive() { return Promise.resolve(); }
  setMicrophoneActive() { return Promise.resolve(); }
  setPositionState(state) {
    const place = "Failed to execute 'setPositionState' on 'MediaSession': ";
    if (state === undefined || state === null || !["duration", "position", "playbackRate"].some((name) => state[name] !== undefined)) return;
    if (state.duration === undefined) throw new TypeError(`${place}The duration must be provided.`);
    const duration = Number(state.duration);
    if (Number.isNaN(duration)) throw new TypeError(`${place}The provided duration cannot be NaN.`);
    if (duration < 0) throw new TypeError(`${place}The provided duration cannot be less than zero.`);
    const position = state.position === undefined ? 0 : double(place, state.position);
    if (position < 0) throw new TypeError(`${place}The provided position cannot be less than zero.`);
    if (position > duration) throw new TypeError(`${place}The provided position cannot be greater than the duration.`);
    if (state.playbackRate !== undefined && double(place, state.playbackRate) === 0) throw new TypeError(`${place}The provided playbackRate cannot be equal to zero.`);
  }
}
let session;
const sessionOf = () => (session ??= new MediaSession(OURS));

// ---- players elsewhere -----------------------------------------------------------------------------------------------------

const remotes = new WeakMap(), elements = new WeakMap(), watches = new WeakMap();

class RemotePlayback extends EventTarget {
  constructor() { refuse(new.target); }
  get state() { return "disconnected"; }
  async cancelWatchAvailability(id) {
    const own = watches.get(this), place = "Failed to execute 'cancelWatchAvailability' on 'RemotePlayback': ";
    ready(this, place);
    if (id === undefined) own.clear();
    else if (!own.delete(id | 0)) throw fail("NotFoundError", `${place}A callback with the given id is not found.`);
  }
  async prompt() {
    ready(this, "Failed to execute 'prompt' on 'RemotePlayback': ");
    throw fail("NotAllowedError", "The prompt was dismissed.");
  }
  async watchAvailability(callback) {
    const own = watches.get(this), place = "Failed to execute 'watchAvailability' on 'RemotePlayback': ";
    need(place, 1, arguments.length);
    if (typeof callback !== "function") throw new TypeError(`${place}parameter 1 is not of type 'Function'.`);
    ready(this, place);
    const id = (own.last = (own.last ?? 0) + 1);
    own.set(id, callback);
    internals.later(() => { if (own.has(id)) callback.call(this, false); });
    return id;
  }
}
listen(RemotePlayback, "connecting", "connect", "disconnect");

function ready(remote, place) {
  if (elements.get(remote).disableRemotePlayback) throw fail("InvalidStateError", `${place}disableRemotePlayback attribute is present.`);
}

function remoteOf(element) {
  let remote = remotes.get(element);
  if (!remote) {
    remotes.set(element, remote = makeTarget(RemotePlayback));
    elements.set(remote, element);
    watches.set(remote, new Map());
  }
  return remote;
}

// ---- picture in picture -----------------------------------------------------------------------------------------------------

const windows = new WeakMap();
let shown = null;

class PictureInPictureWindow extends EventTarget {
  constructor() { refuse(new.target); }
  get width() { return windows.get(this).width; }
  get height() { return windows.get(this).height; }
}
listen(PictureInPictureWindow, "resize");

class PictureInPictureEvent extends Event {
  #window;
  constructor(type, init) {
    need("Failed to construct 'PictureInPictureEvent': ", 2, arguments.length);
    super(type, init);
    if (!windows.has(init?.pictureInPictureWindow)) throw new TypeError("Failed to construct 'PictureInPictureEvent': Failed to read the 'pictureInPictureWindow' property from 'PictureInPictureEventInit': Required member is undefined.");
    this.#window = init.pictureInPictureWindow;
  }
  get pictureInPictureWindow() { return this.#window; }
}

const tell = (element, type, pictureInPictureWindow) => fire(element, new PictureInPictureEvent(type, { bubbles: true, pictureInPictureWindow }));

function leave() {
  const { element, frame } = shown;
  shown = null;
  windows.set(frame, { width: 0, height: 0 });
  internals.later(() => tell(element, "leavepictureinpicture", frame));
}

async function openPicture(element) {
  const place = "Failed to execute 'requestPictureInPicture' on 'HTMLVideoElement': ";
  if (element.readyState === 0) throw fail("InvalidStateError", `${place}Metadata for the video element are not loaded yet.`);
  if (element.videoWidth === 0) throw fail("InvalidStateError", `${place}The video element has no video track.`);
  if (element.disablePictureInPicture) throw fail("InvalidStateError", `${place}"disablePictureInPicture" attribute is present.`);
  if (shown?.element === element) return shown.frame;
  if (shown) leave();
  const frame = makeTarget(PictureInPictureWindow);
  // As wide as Chromium's window for a video of this shape.
  const height = Math.round((320 * element.videoHeight) / element.videoWidth);
  windows.set(frame, { width: 320, height });
  shown = { element, frame };
  internals.later(() => tell(element, "enterpictureinpicture", frame));
  return frame;
}

async function closePicture() {
  if (!shown) throw fail("InvalidStateError", "Failed to execute 'exitPictureInPicture' on 'Document': There is no Picture-in-Picture element in this document.");
  leave();
}

// The default sink is the only one.
async function setSink(id = "") {
  if (id !== "") throw fail("NotFoundError", "Requested device not found");
}

const pictureElement = () => shown?.element ?? null;

// ---- counts ------------------------------------------------------------------------------------------------------------------------

class VideoPlaybackQuality {
  #time = performance.now();
  #count;
  constructor(ours, count) {
    if (ours !== OURS) refuse(new.target);
    this.#count = count;
  }
  get creationTime() { return this.#time; }
  get totalVideoFrames() { return this.#count; }
  get droppedVideoFrames() { return 0; }
  get corruptedVideoFrames() { return 0; }
}
const qualityOf = (count) => new VideoPlaybackQuality(OURS, count);

class MediaCapabilities {
  constructor(ours) { if (ours !== OURS) refuse(new.target); }
  async decodingInfo(given) { return info("decodingInfo", given); }
  async encodingInfo(given) { return { ...info("encodingInfo", given), configuration: undefined }; }
}

function info(name, given) {
  const place = `Failed to execute '${name}' on 'MediaCapabilities': `;
  need(place, 1, given === undefined ? 0 : 1);
  if (!given.video && !given.audio) throw new TypeError(`${place}The configuration dictionary has neither |video| nor |audio| specified and needs at least one of them.`);
  const probe = document.createElement("video");
  const supported = [given.video, given.audio].every((part) => !part || probe.canPlayType(`${part.contentType}`) !== "");
  return { powerEfficient: false, smooth: supported, supported, keySystemAccess: null };
}
let capabilities;
const capabilitiesOf = () => (capabilities ??= new MediaCapabilities(OURS));

const classes = { MediaMetadata, MediaSession, RemotePlayback, PictureInPictureWindow, PictureInPictureEvent, VideoPlaybackQuality, MediaCapabilities };
expose(...Object.values(classes));
return { ...classes, sessionOf, remoteOf, openPicture, closePicture, pictureElement, qualityOf, capabilitiesOf, setSink };
