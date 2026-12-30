// Contexts of Web Audio. Their time goes on as that of a machine whose speakers nobody hears; sounds are not computed: an offline
// context gives silence, and what is decoded is silence as long as the file, but for WAV files.
const base = library("audio_params.js"), nodes = library("audio_nodes.js");
const { AudioParam, AudioBuffer, AudioNode, MOST, stateOf: ofNode, range, makeParam, makeBuffer, makeNode } = base;
const { expose, move, refuse, makeTarget, need, listen, fire, fail, double } = library("shape.js");
const { EventTarget, Event } = window;

const contexts = new WeakMap();
const contextOf = (value) => contexts.get(value);
const own = (value) => {
  const context = contexts.get(value);
  if (!context) throw new TypeError("Illegal invocation");
  return context;
};
nodes.useContexts(contextOf);

const LOUD = 44100;
// Sound is made by so many frames at a time.
const PIECE = 128;
// How long the thread of sound takes to answer.
const ANSWER_MS = 2;

// What a context is beside its object.
class Context {
  constructor(object, rate, state) {
    Object.assign(this, { object, rate, state, before: 0, since: null, waiting: new Map() });
    contexts.set(object, this);
    this.destination = makeNode(nodes.AudioDestinationNode, this, nodes.shapes.Destination);
  }
  time() {
    const seconds = this.before + (this.since === null ? 0 : (internals.now() - this.since) / 1000);
    return (Math.floor((seconds * this.rate) / PIECE) * PIECE) / this.rate;
  }
  runs() { if (this.since === null) this.since = internals.now(); }
  rests() {
    this.before = this.time();
    this.since = null;
  }
  // Calls back when its time is that late; asked again under the same key, only the last counts.
  when(time, key, callback) {
    const wait = { time, callback };
    this.waiting.set(key, wait);
    if (this.since !== null) this.arm(key, wait);
  }
  arm(key, wait) {
    internals.after(Math.max(wait.time - this.time(), 0) * 1000 + 1, () => {
      if (this.waiting.get(key) !== wait || this.since === null) return;
      this.waiting.delete(key);
      wait.callback();
    });
  }
  say(state) {
    this.state = state;
    internals.after(ANSWER_MS, () => fire(this.object, "statechange"));
  }
}

// ---- the listener ----------------------------------------------------------------------------------------------------------------

const listeners = new WeakMap();
const AXES = { positionX: 0, positionY: 0, positionZ: 0, forwardX: 0, forwardY: 0, forwardZ: -1, upX: 0, upY: 1, upZ: 0 };
class AudioListener {
  constructor() { refuse(new.target); }
  setOrientation(x, y, z, upX, upY, upZ) { turn(this, ["forwardX", "forwardY", "forwardZ", "upX", "upY", "upZ"], [x, y, z, upX, upY, upZ]); }
  setPosition(x, y, z) { turn(this, ["positionX", "positionY", "positionZ"], [x, y, z]); }
}
function turn(listener, names, values) { names.forEach((name, i) => { listeners.get(listener)[name].value = values[i]; }); }
for (const name of Object.keys(AXES)) {
  const reads = { get [name]() { return listeners.get(this)[name]; } };
  Object.defineProperty(AudioListener.prototype, name, { get: Object.getOwnPropertyDescriptor(reads, name).get, enumerable: true, configurable: true });
}
function listenerOf(context) {
  if (!context.listener) {
    context.listener = Object.create(AudioListener.prototype);
    listeners.set(context.listener, Object.fromEntries(Object.entries(AXES).map(([name, value]) => [name, makeParam(context, `AudioListener.${name}`, [value])])));
  }
  return context.listener;
}

class AudioWorklet {
  constructor() { refuse(new.target); }
  async addModule() { throw fail("AbortError", "blinkrun: there are no worklets of audio."); }
}

// ---- every context -----------------------------------------------------------------------------------------------------------------

const make = (context, Class, ...rest) => new Class(context, ...rest);
const calling = (name) => `Failed to execute '${name}' on 'BaseAudioContext': `;

class BaseAudioContext extends EventTarget {
  constructor() { refuse(new.target); }
  get destination() { return own(this).destination; }
  get sampleRate() { return own(this).rate; }
  get currentTime() { return own(this).time(); }
  get listener() { return listenerOf(own(this)); }
  get state() { return own(this).state; }
  createAnalyser() { return make(this, nodes.AnalyserNode); }
  createBiquadFilter() { return make(this, nodes.BiquadFilterNode); }
  createBuffer(channels, length, rate) {
    need(calling("createBuffer"), 3, arguments.length);
    return makeBuffer(calling("createBuffer"), channels, length, rate);
  }
  createBufferSource() { return make(this, nodes.AudioBufferSourceNode); }
  createChannelMerger(count) { return nodes.makeMerger(calling("createChannelMerger"), own(this), count); }
  createChannelSplitter(count) { return nodes.makeSplitter(calling("createChannelSplitter"), own(this), count); }
  createConstantSource() { return make(this, nodes.ConstantSourceNode); }
  createConvolver() { return make(this, nodes.ConvolverNode); }
  createDelay(longest = 1) {
    const place = calling("createDelay"), time = double(place, longest);
    if (time <= 0 || time >= 180) throw fail("NotSupportedError", `${place}${range("max delay time", time, 0, 180, "(", ")")}`);
    return make(this, nodes.DelayNode, { maxDelayTime: time });
  }
  createDynamicsCompressor() { return make(this, nodes.DynamicsCompressorNode); }
  createGain() { return make(this, nodes.GainNode); }
  createIIRFilter(forward, back) {
    need(calling("createIIRFilter"), 2, arguments.length);
    return nodes.makeFilter(calling("createIIRFilter"), own(this), forward, back);
  }
  createOscillator() { return make(this, nodes.OscillatorNode); }
  createPanner() { return make(this, nodes.PannerNode); }
  createPeriodicWave(real, imag) {
    need(calling("createPeriodicWave"), 2, arguments.length);
    nodes.checkWave(calling("createPeriodicWave"), real, imag);
    return make(this, nodes.PeriodicWave, { real, imag });
  }
  createScriptProcessor(given = 0, inputs = 2, outputs = 2) {
    const size = given >>> 0, isPower = (size & (size - 1)) === 0 && size >= 256 && size <= 16384;
    if (size !== 0 && !isPower) throw fail("IndexSizeError", `${calling("createScriptProcessor")}buffer size (${size}) must be 0 or a power of two between 256 and 16384.`);
    return makeNode(nodes.ScriptProcessorNode, own(this), { ...nodes.shapes.ScriptProcessor, count: inputs }, { size: size || 2048 });
  }
  createStereoPanner() { return make(this, nodes.StereoPannerNode); }
  createWaveShaper() { return make(this, nodes.WaveShaperNode); }
  decodeAudioData(data, onDone, onFailed) {
    try { need(calling("decodeAudioData"), 1, arguments.length); } catch (error) { return Promise.reject(error); }
    return decode(own(this), data, onDone, onFailed);
  }
  get audioWorklet() { return (own(this).worklet ??= Object.create(AudioWorklet.prototype)); }
}
listen(BaseAudioContext, "statechange");

function decode(context, data, onDone, onFailed) {
  if (!(data instanceof ArrayBuffer)) return Promise.reject(new TypeError(`${calling("decodeAudioData")}parameter 1 is not of type 'ArrayBuffer'.`));
  if (data.detached) return Promise.reject(fail("DataCloneError", "Cannot decode detached ArrayBuffer"));
  const bytes = data.transfer();
  return new Promise((resolve, reject) => {
    internals.later(() => {
      const buffer = readWave(bytes, context.rate) ?? silence(internals.soundLength(new Uint8Array(bytes)), context.rate);
      if (buffer) {
        resolve(buffer);
        if (typeof onDone === "function") onDone(buffer);
        return;
      }
      const error = fail("EncodingError", "Unable to decode audio data");
      reject(error);
      if (typeof onFailed === "function") onFailed(error);
    });
  });
}

const silence = (seconds, rate) => (seconds > 0 ? makeBuffer("", 2, Math.max(Math.round(seconds * rate), 1), rate) : null);

// The sound of a WAV file with plain numbers.
function readWave(bytes, rate) {
  const view = new DataView(bytes), word = (at) => String.fromCharCode(...new Uint8Array(bytes, at, 4));
  if (bytes.byteLength < 44 || word(0) !== "RIFF" || word(8) !== "WAVE") return null;
  let kind = 0, channels = 0, pace = 0, bits = 0;
  for (let at = 12; at + 8 <= bytes.byteLength;) {
    const name = word(at), size = Math.min(view.getUint32(at + 4, true), bytes.byteLength - at - 8), from = at + 8;
    if (name === "fmt " && size >= 16) [kind, channels, pace, bits] = [view.getUint16(from, true), view.getUint16(from + 2, true), view.getUint32(from + 4, true), view.getUint16(from + 14, true)];
    if (name === "data" && channels > 0) {
      const wide = bits / 8, frames = Math.floor(size / (wide * channels)), length = Math.round((frames * rate) / pace);
      const read = { 8: (p) => (view.getUint8(p) - 128) / 128, 16: (p) => view.getInt16(p, true) / 32768, 24: (p) => ((view.getInt8(p + 2) << 16) | view.getUint16(p, true)) / 8388608, 32: (p) => (kind === 3 ? view.getFloat32(p, true) : view.getInt32(p, true) / 2147483648) }[bits];
      if (!read || length < 1) return null;
      const made = makeBuffer("", channels, length, rate);
      for (let c = 0; c < channels; c++) {
        const own = made.getChannelData(c), sample = (i) => read(from + (Math.min(i, frames - 1) * channels + c) * wide);
        for (let i = 0; i < length; i++) {
          const place = (i * pace) / rate, left = Math.floor(place), share = place - left;
          own[i] = share === 0 ? sample(left) : sample(left) * (1 - share) + sample(left + 1) * share;
        }
      }
      return made;
    }
    at = from + size + (size & 1);
  }
  return null;
}

// ---- contexts that play ------------------------------------------------------------------------------------------------------------

const HINTS = { interactive: 0.01, balanced: 0.025, playback: 0.04 };

class AudioContext extends BaseAudioContext {
  constructor(options = undefined) {
    const made = makeTarget(new.target), place = "Failed to construct 'AudioContext': ", hint = options?.latencyHint ?? "interactive";
    if (typeof hint !== "number" && !(`${hint}` in HINTS)) {
      throw new TypeError(`${place}Failed to read the 'latencyHint' property from 'AudioContextOptions': The provided value '${hint}' is not a valid enum value of type AudioContextLatencyCategory.`);
    }
    const rate = options?.sampleRate === undefined ? LOUD : double(place, options.sampleRate);
    if (rate < 3000 || rate > 768000) throw fail("NotSupportedError", `${place}The hardware sample rate provided (${rate}) is outside the range [3000, 768000].`);
    const context = new Context(made, rate, "running");
    context.latency = typeof hint === "number" ? Math.min(Math.max(hint, 0.01), 0.5) : HINTS[hint];
    context.runs();
    internals.after(ANSWER_MS * 2, () => fire(made, "statechange"));
    return made;
  }
  get baseLatency() { return own(this).latency; }
  get outputLatency() { return 0; }
  async close() {
    const context = own(this);
    if (context.state === "closed") throw fail("InvalidStateError", "Cannot close a closed AudioContext.");
    context.rests();
    await answered(ANSWER_MS / 2);
    context.say("closed");
  }
  createMediaElementSource(element) { return nodes.listenTo("Failed to execute 'createMediaElementSource' on 'AudioContext': ", own(this), element); }
  createMediaStreamDestination() { return make(this, nodes.MediaStreamAudioDestinationNode); }
  createMediaStreamSource(stream) { return nodes.listenToStream("Failed to execute 'createMediaStreamSource' on 'AudioContext': ", own(this), stream); }
  getOutputTimestamp() { return { contextTime: own(this).time(), performanceTime: performance.now() }; }
  async resume() {
    const context = own(this);
    if (context.state === "closed") throw fail("InvalidStateError", "Cannot resume a closed AudioContext.");
    if (context.state === "running") return;
    await answered(ANSWER_MS);
    context.runs();
    context.say("running");
    for (const [key, wait] of context.waiting) context.arm(key, wait);
  }
  async suspend() {
    const context = own(this);
    if (context.state === "closed") throw fail("InvalidStateError", "Cannot suspend a closed AudioContext.");
    if (context.state === "suspended") return;
    await answered(ANSWER_MS);
    context.rests();
    context.say("suspended");
  }
  get sinkId() { return ""; }
  async setSinkId(id) { if (`${id}` !== "") throw fail("NotFoundError", "AudioContext.setSinkId(): failed: the device " + id + " is not found."); }
}
listen(AudioContext, "error", "sinkchange");
const { performance } = window;
const answered = (delay) => new Promise((done) => internals.after(delay, done));

// ---- contexts that only compute --------------------------------------------------------------------------------------------------

class OfflineAudioCompletionEvent extends Event {
  #buffer;
  constructor(type, init) {
    need("Failed to construct 'OfflineAudioCompletionEvent': ", 2, arguments.length);
    super(type, init);
    this.#buffer = init.renderedBuffer;
  }
  get renderedBuffer() { return this.#buffer; }
}
class AudioProcessingEvent extends Event {
  #init;
  constructor(type, init) {
    need("Failed to construct 'AudioProcessingEvent': ", 2, arguments.length);
    super(type, init);
    this.#init = init;
  }
  get playbackTime() { return this.#init.playbackTime; }
  get inputBuffer() { return this.#init.inputBuffer; }
  get outputBuffer() { return this.#init.outputBuffer; }
}

class OfflineAudioContext extends BaseAudioContext {
  constructor(first, frames = undefined, pace = undefined) {
    const place = "Failed to construct 'OfflineAudioContext': ", isNamed = typeof first === "object" && first !== null;
    need(place, 1, arguments.length);
    if (!isNamed) need(place, 3, arguments.length);
    const channels = isNamed ? first.numberOfChannels ?? 1 : first >>> 0, length = (isNamed ? first.length : frames) >>> 0, rate = double(place, isNamed ? first.sampleRate : pace);
    if (length === 0) throw fail("NotSupportedError", `${place}The number of frames provided (0) is less than the minimum bound (1).`);
    if (channels < 1 || channels > 32) throw fail("NotSupportedError", `${place}${range("number of channels", channels, 1, 32)}`);
    if (rate < 3000 || rate > 768000) throw fail("NotSupportedError", `${place}${range("sample rate", rate, 3000, 768000)}`);
    const made = makeTarget(new.target), context = new Context(made, rate, "suspended");
    Object.assign(context, { length, channels, hasBegun: false });
    ofNode(context.destination).count = channels;
    return made;
  }
  get length() { return own(this).length; }
  async resume() { throw fail("InvalidStateError", "Failed to execute 'resume' on 'OfflineAudioContext': cannot resume an offline context that has not started"); }
  async startRendering() {
    const context = own(this);
    if (context.hasBegun) throw fail("InvalidStateError", "Failed to execute 'startRendering' on 'OfflineAudioContext': cannot startRendering when an OfflineAudioContext is running");
    context.hasBegun = true;
    const buffer = makeBuffer("", context.channels, context.length, context.rate);
    context.say("running");
    await answered(ANSWER_MS);
    context.before = (Math.ceil(context.length / PIECE) * PIECE) / context.rate;
    context.say("closed");
    internals.after(ANSWER_MS, () => fire(this, new OfflineAudioCompletionEvent("complete", { renderedBuffer: buffer })));
    return buffer;
  }
  async suspend() { throw fail("InvalidStateError", "Failed to execute 'suspend' on 'OfflineAudioContext': blinkrun computes no sound"); }
}
listen(OfflineAudioContext, "complete");
move(OfflineAudioContext, "length");

const classes = { BaseAudioContext, AudioContext, OfflineAudioContext, OfflineAudioCompletionEvent, AudioProcessingEvent, AudioListener, AudioWorklet };
expose(...Object.values(classes));
// Members that came late come last there.
move(AudioContext, "sinkId", "onsinkchange", "setSinkId");
move(BaseAudioContext, "audioWorklet");
const { shapes, useContexts, makeMerger, makeSplitter, makeFilter, listenTo, listenToStream, checkWave, ...rest } = nodes;
return { ...classes, ...rest, AudioParam, AudioBuffer, AudioNode };
