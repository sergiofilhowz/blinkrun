// The nodes of Web Audio, by a table of what headless Chromium says of each. They hear nothing: an analyser finds silence.
const { AudioNode, AudioParam, MOST, states, stateOf, range, isBuffer, makeNode } = library("audio_params.js");
const { expose, move, refuse, need, listen, fire, float, double, choice, fail } = library("shape.js");
const { HTMLMediaElement } = window;

const half = (context) => context.rate / 2;
const wide = (value, rate) => () => [value, -MOST, MOST, rate];
const space = (value) => wide(value, "a-rate");
const stereo = { mode: "clamped-max", limits: "stereo" };
const fixed = (value, least, most) => () => [value, least, most, "k-rate", true];

const shapes = {
  Destination: { kind: "Destination", outputs: 0, mode: "explicit", limits: "output" },
  Gain: { kind: "Gain", params: { gain: wide(1) } },
  Oscillator: { kind: "Oscillator", inputs: 0, params: { frequency: (c) => [440, -half(c), half(c)], detune: () => [0, -153600, 153600] } },
  Analyser: { kind: "Analyser" },
  BiquadFilter: {
    kind: "BiquadFilter", params: { frequency: (c) => [350, 0, half(c)], detune: () => [0, -153600, 153600], Q: wide(1), gain: () => [0, -MOST, 1541.273681640625] },
  },
  BufferSource: { kind: "AudioBufferSource", inputs: 0, params: { playbackRate: () => [1, -MOST, MOST, "k-rate", true], detune: () => [0, -MOST, MOST, "k-rate", true] } },
  ChannelMerger: { kind: "ChannelMerger", inputs: 6, count: 1, mode: "explicit", limits: "fixed" },
  ChannelSplitter: { kind: "ChannelSplitter", outputs: 6, count: 6, mode: "explicit", view: "discrete", limits: "fixed" },
  ConstantSource: { kind: "ConstantSource", inputs: 0, params: { offset: wide(1) } },
  Convolver: { kind: "Convolver", ...stereo },
  Delay: { kind: "Delay", params: { delayTime: (c, { longest }) => [0, 0, longest] } },
  DynamicsCompressor: {
    kind: "DynamicsCompressor", ...stereo,
    params: { threshold: fixed(-24, -100, 0), knee: fixed(30, 0, 40), ratio: fixed(12, 1, 20), attack: fixed(0.003, 0, 1), release: fixed(0.25, 0, 1) },
  },
  Panner: {
    kind: "Panner", ...stereo,
    params: { positionX: space(0), positionY: space(0), positionZ: space(0), orientationX: space(1), orientationY: space(0), orientationZ: space(0) },
  },
  StereoPanner: { kind: "StereoPanner", ...stereo, params: { pan: () => [0, -1, 1] } },
  WaveShaper: { kind: "WaveShaper" },
  ScriptProcessor: { kind: "ScriptProcessor", mode: "explicit" },
  StreamDestination: { kind: "MediaStreamAudioDestination", outputs: 0, mode: "explicit" },
  ElementSource: { kind: "MediaElementAudioSource", inputs: 0 },
  StreamSource: { kind: "MediaStreamAudioSource", inputs: 0 },
  IIRFilter: { kind: "IIRFilter" },
};

// The context a constructor is given; audio.js knows them.
let contextOf;
const useContexts = (reader) => { contextOf = reader; };

function open(Class, count) {
  const place = `Failed to construct '${Class.name}': `;
  need(place, Class.length, count);
  return place;
}

function contextFor(place, value) {
  const context = contextOf(value);
  if (!context) throw new TypeError(`${place}parameter 1 is not of type 'BaseAudioContext'.`);
  return context;
}

// Takes what the options of a constructor say.
function settle(place, node, options, ...names) {
  if (options === undefined || options === null) return node;
  if (typeof options !== "object" && typeof options !== "function") throw new TypeError(`${place}The provided value is not of type '${node.constructor.name.replace(/Node$/, "")}Options'.`);
  for (const name of ["channelCount", "channelCountMode", "channelInterpretation", ...names]) {
    if (options[name] === undefined) continue;
    if (node[name] instanceof AudioParam) node[name].value = options[name];
    else node[name] = options[name];
  }
  return node;
}

const params = (Class, ...names) => {
  for (const name of names) {
    const reads = { get [name]() { return stateOf(this)[name]; } };
    Object.defineProperty(Class.prototype, name, { get: Object.getOwnPropertyDescriptor(reads, name).get, configurable: true, enumerable: true });
  }
};
const setting = (name, Class) => `Failed to set the '${name}' property on '${Class}': `;

// ---- sources that begin and end ------------------------------------------------------------------------------------------

class AudioScheduledSourceNode extends AudioNode {
  constructor() { refuse(new.target); }
  start(when = 0) { begin(this, when); }
  stop(when = 0) {
    const place = "Failed to execute 'stop' on 'AudioScheduledSourceNode': ", state = stateOf(this), at = double(place, when);
    if (state.from === undefined) throw fail("InvalidStateError", `${place}cannot call stop without calling start first.`);
    if (at < 0) throw new RangeError(`${place}The stop time provided (${at}) is less than the minimum bound (0).`);
    state.until = Math.max(at, state.context.time());
    awaitEnd(state);
  }
}
listen(AudioScheduledSourceNode, "ended");

function begin(node, when, length = Infinity) {
  const place = "Failed to execute 'start' on 'AudioScheduledSourceNode': ", state = stateOf(node), at = double(place, when);
  if (state.from !== undefined) throw fail("InvalidStateError", `${place}cannot call start more than once.`);
  if (at < 0) throw new RangeError(`${place}The start time provided (${at}) is less than the minimum bound (0).`);
  state.from = Math.max(at, state.context.time());
  state.until = state.from + length;
  awaitEnd(state);
}

// `ended` comes when the context's time does; a context that stands still holds it back.
function awaitEnd(state) {
  if (state.until === Infinity || state.hasEnded) return;
  const { context } = state;
  context.when(state.until, state, () => {
    if (state.hasEnded || state.until > context.time() + 0.001) return awaitEnd(state);
    state.hasEnded = true;
    fire(state.object, "ended");
  });
}

const WAVES = ["sine", "square", "sawtooth", "triangle", "custom"];
class OscillatorNode extends AudioScheduledSourceNode {
  constructor(context, options = undefined) {
    const place = open(new.target, arguments.length), node = makeNode(new.target, contextFor(place, context), shapes.Oscillator, { wave: "sine" });
    settle(place, node, options, "type", "frequency", "detune");
    if (options?.periodicWave) node.setPeriodicWave(options.periodicWave);
    return node;
  }
  get type() { return stateOf(this).wave; }
  set type(given) {
    if (`${given}` === "custom") throw fail("InvalidStateError", `${setting("type", "OscillatorNode")}'type' cannot be set directly to 'custom'.  Use setPeriodicWave() to create a custom Oscillator type.`);
    if (WAVES.includes(`${given}`)) stateOf(this).wave = `${given}`;
  }
  setPeriodicWave(wave) {
    if (!(wave instanceof PeriodicWave)) throw new TypeError("Failed to execute 'setPeriodicWave' on 'OscillatorNode': parameter 1 is not of type 'PeriodicWave'.");
    stateOf(this).wave = "custom";
  }
}

class AudioBufferSourceNode extends AudioScheduledSourceNode {
  constructor(context, options = undefined) {
    const place = open(new.target, arguments.length);
    const node = makeNode(new.target, contextFor(place, context), shapes.BufferSource, { buffer: null, loops: false, loopStart: 0, loopEnd: 0 });
    return settle(place, node, options, "buffer", "playbackRate", "detune", "loop", "loopStart", "loopEnd");
  }
  get buffer() { return stateOf(this).buffer; }
  set buffer(given) {
    const state = stateOf(this), place = setting("buffer", "AudioBufferSourceNode");
    if (given !== null && given !== undefined && !isBuffer(given)) throw new TypeError(`${place}Failed to convert value to 'AudioBuffer'.`);
    if (given && state.hadBuffer) throw fail("InvalidStateError", `${place}Cannot set buffer to non-null after it has been already been set to a non-null buffer`);
    state.buffer = given ?? null;
    if (given) state.hadBuffer = true;
    if (given && state.from !== undefined) play(state);
  }
  get loop() { return stateOf(this).loops; }
  set loop(given) { stateOf(this).loops = !!given; }
  get loopStart() { return stateOf(this).loopStart; }
  set loopStart(given) { stateOf(this).loopStart = double(setting("loopStart", "AudioBufferSourceNode"), given); }
  get loopEnd() { return stateOf(this).loopEnd; }
  set loopEnd(given) { stateOf(this).loopEnd = double(setting("loopEnd", "AudioBufferSourceNode"), given); }
  start(when = 0, offset = 0, duration = Infinity) {
    const state = stateOf(this);
    state.offset = Number(offset);
    state.length = Number(duration);
    begin(this, when);
    play(state);
  }
}

function play(state) {
  if (!state.buffer) return;
  const pace = Math.abs(state.playbackRate.value) * 2 ** (state.detune.value / 1200);
  const left = state.loops ? Infinity : Math.max(state.buffer.duration - state.offset, 0) / pace;
  state.until = Math.min(state.until, state.from + Math.min(left, state.length));
  awaitEnd(state);
}

class ConstantSourceNode extends AudioScheduledSourceNode {
  constructor(context, options = undefined) {
    const place = open(new.target, arguments.length);
    return settle(place, makeNode(new.target, contextFor(place, context), shapes.ConstantSource), options, "offset");
  }
}

// ---- what sounds pass through ------------------------------------------------------------------------------------------------

class AudioDestinationNode extends AudioNode {
  constructor() { refuse(new.target); }
  get maxChannelCount() { return 2; }
}

class GainNode extends AudioNode {
  constructor(context, options = undefined) {
    const place = open(new.target, arguments.length);
    return settle(place, makeNode(new.target, contextFor(place, context), shapes.Gain), options, "gain");
  }
}

class DelayNode extends AudioNode {
  constructor(context, options = undefined) {
    const place = open(new.target, arguments.length), longest = options?.maxDelayTime === undefined ? 1 : double(place, options.maxDelayTime);
    if (longest <= 0 || longest >= 180) throw fail("NotSupportedError", `${place}${range("max delay time", longest, 0, 180, "(", ")")}`);
    return settle(place, makeNode(new.target, contextFor(place, context), shapes.Delay, { longest }), options, "delayTime");
  }
}

class StereoPannerNode extends AudioNode {
  constructor(context, options = undefined) {
    const place = open(new.target, arguments.length);
    return settle(place, makeNode(new.target, contextFor(place, context), shapes.StereoPanner), options, "pan");
  }
}

class DynamicsCompressorNode extends AudioNode {
  constructor(context, options = undefined) {
    const place = open(new.target, arguments.length);
    return settle(place, makeNode(new.target, contextFor(place, context), shapes.DynamicsCompressor), options, "threshold", "knee", "ratio", "attack", "release");
  }
  get threshold() { return stateOf(this).threshold; }
  get knee() { return stateOf(this).knee; }
  get ratio() { return stateOf(this).ratio; }
  get reduction() { return 0; }
}

const FILTERS = ["lowpass", "highpass", "bandpass", "lowshelf", "highshelf", "peaking", "notch", "allpass"];
function respond(place, [frequencies, sizes, phases], response) {
  need(place, 3, phases === undefined ? 2 : 3);
  for (const [name, list] of [["magResponse", sizes], ["phaseResponse", phases]]) {
    if (list.length !== frequencies.length) throw fail("InvalidAccessError", `${place}The ${name} length provided (${list.length}) is outside the range [${frequencies.length}, ${frequencies.length}].`);
  }
  frequencies.forEach((frequency, i) => { [sizes[i], phases[i]] = response(frequency); });
}

// The answer of a filter to a frequency, by its coefficients.
function answer(forward, back, rate, frequency) {
  if (!(frequency >= 0 && frequency <= rate / 2)) return [NaN, NaN];
  const w = (2 * Math.PI * frequency) / rate;
  const sum = (list) => list.reduce(([re, im], c, k) => [re + c * Math.cos(w * k), im - c * Math.sin(w * k)], [0, 0]);
  const [a, b] = sum(forward), [c, d] = sum(back), size = c * c + d * d;
  const re = (a * c + b * d) / size, im = (b * c - a * d) / size;
  return [Math.hypot(re, im), Math.atan2(im, re)];
}

// The audio EQ cookbook, as the specification takes it.
function coefficients(kind, frequency, rate, q, gain) {
  const w = (2 * Math.PI * frequency) / rate, cos = Math.cos(w), sin = Math.sin(w), A = 10 ** (gain / 40);
  const db = sin / (2 * 10 ** (q / 20)), a = sin / (2 * q), s = (sin / 2) * Math.SQRT2, r = 2 * s * Math.sqrt(A);
  switch (kind) {
    case "lowpass": return [[(1 - cos) / 2, 1 - cos, (1 - cos) / 2], [1 + db, -2 * cos, 1 - db]];
    case "highpass": return [[(1 + cos) / 2, -(1 + cos), (1 + cos) / 2], [1 + db, -2 * cos, 1 - db]];
    case "bandpass": return [[a, 0, -a], [1 + a, -2 * cos, 1 - a]];
    case "notch": return [[1, -2 * cos, 1], [1 + a, -2 * cos, 1 - a]];
    case "allpass": return [[1 - a, -2 * cos, 1 + a], [1 + a, -2 * cos, 1 - a]];
    case "peaking": return [[1 + a * A, -2 * cos, 1 - a * A], [1 + a / A, -2 * cos, 1 - a / A]];
    case "lowshelf": return [[A * (A + 1 - (A - 1) * cos + r), 2 * A * (A - 1 - (A + 1) * cos), A * (A + 1 - (A - 1) * cos - r)], [A + 1 + (A - 1) * cos + r, -2 * (A - 1 + (A + 1) * cos), A + 1 + (A - 1) * cos - r]];
    default: return [[A * (A + 1 + (A - 1) * cos + r), -2 * A * (A - 1 + (A + 1) * cos), A * (A + 1 + (A - 1) * cos - r)], [A + 1 - (A - 1) * cos + r, 2 * (A - 1 - (A + 1) * cos), A + 1 - (A - 1) * cos - r]];
  }
}

class BiquadFilterNode extends AudioNode {
  constructor(context, options = undefined) {
    const place = open(new.target, arguments.length);
    return settle(place, makeNode(new.target, contextFor(place, context), shapes.BiquadFilter, { filter: "lowpass" }), options, "type", "frequency", "detune", "Q", "gain");
  }
  get type() { return stateOf(this).filter; }
  set type(given) { if (FILTERS.includes(`${given}`)) stateOf(this).filter = `${given}`; }
  getFrequencyResponse(frequencies, sizes, phases) {
    const { context, filter, frequency, detune, Q, gain } = stateOf(this);
    const made = coefficients(filter, frequency.value * 2 ** (detune.value / 1200), context.rate, Q.value, gain.value);
    respond("Failed to execute 'getFrequencyResponse' on 'BiquadFilterNode': ", [frequencies, sizes, phases], (f) => answer(...made, context.rate, f));
  }
}

class IIRFilterNode extends AudioNode {
  constructor(context, options) {
    const place = open(new.target, arguments.length), own = contextFor(place, context);
    for (const name of ["feedback", "feedforward"]) if (options?.[name] === undefined) throw new TypeError(`${place}Failed to read the '${name}' property from 'IIRFilterOptions': Required member is undefined.`);
    return settle(place, makeFilter(place, own, options.feedforward, options.feedback, new.target), options);
  }
  getFrequencyResponse(frequencies, sizes, phases) {
    const { context, forward, back } = stateOf(this);
    respond("Failed to execute 'getFrequencyResponse' on 'IIRFilterNode': ", [frequencies, sizes, phases], (f) => answer(forward, back, context.rate, f));
  }
}

function makeFilter(place, context, ahead, behind, Class = IIRFilterNode) {
  const forward = [...ahead].map((v) => double(place, v)), back = [...behind].map((v) => double(place, v));
  for (const [name, list] of [["feedforward", forward], ["feedback", back]]) {
    if (list.length < 1 || list.length > 20) throw fail("NotSupportedError", `${place}The number of ${name} coefficients provided (${list.length}) is outside the range [1, 20].`);
  }
  if (forward.every((v) => v === 0)) throw fail("InvalidStateError", `${place}At least one feedforward coefficient must be non-zero.`);
  if (back[0] === 0) throw fail("InvalidStateError", `${place}First feedback coefficient cannot be zero.`);
  return makeNode(Class, context, shapes.IIRFilter, { forward, back });
}

class ConvolverNode extends AudioNode {
  constructor(context, options = undefined) {
    const place = open(new.target, arguments.length);
    const node = makeNode(new.target, contextFor(place, context), shapes.Convolver, { buffer: null, normalizes: !options?.disableNormalization });
    return settle(place, node, options, "buffer");
  }
  get buffer() { return stateOf(this).buffer; }
  set buffer(given) {
    if (given !== null && given !== undefined && !isBuffer(given)) throw new TypeError(`${setting("buffer", "ConvolverNode")}Failed to convert value to 'AudioBuffer'.`);
    stateOf(this).buffer = given ?? null;
  }
  get normalize() { return stateOf(this).normalizes; }
  set normalize(given) { stateOf(this).normalizes = !!given; }
}

class WaveShaperNode extends AudioNode {
  constructor(context, options = undefined) {
    const place = open(new.target, arguments.length);
    return settle(place, makeNode(new.target, contextFor(place, context), shapes.WaveShaper, { curve: null, oversample: "none" }), options, "curve", "oversample");
  }
  get curve() { return stateOf(this).curve; }
  set curve(given) {
    if (given && given.length < 2) throw fail("InvalidAccessError", `${setting("curve", "WaveShaperNode")}The curve length provided (${given.length}) is less than the minimum bound (2).`);
    stateOf(this).curve = given ? Float32Array.from(given) : null;
  }
  get oversample() { return stateOf(this).oversample; }
  set oversample(given) { if (["none", "2x", "4x"].includes(`${given}`)) stateOf(this).oversample = `${given}`; }
}

class ChannelMergerNode extends AudioNode {
  constructor(context, options = undefined) {
    const place = open(new.target, arguments.length);
    return settle(place, makeMerger(place, contextFor(place, context), options?.numberOfInputs, new.target), options);
  }
}
class ChannelSplitterNode extends AudioNode {
  constructor(context, options = undefined) {
    const place = open(new.target, arguments.length);
    return settle(place, makeSplitter(place, contextFor(place, context), options?.numberOfOutputs, new.target), options);
  }
}
function parts(place, what, given = 6) {
  const count = given >>> 0;
  if (count < 1 || count > 32) throw fail("IndexSizeError", `${place}${range(what, count, 1, 32)}`);
  return count;
}
const makeMerger = (place, context, given, Class = ChannelMergerNode) => makeNode(Class, context, { ...shapes.ChannelMerger, inputs: parts(place, "number of inputs", given) });
const makeSplitter = (place, context, given, Class = ChannelSplitterNode) => {
  const outputs = parts(place, "number of outputs", given);
  return makeNode(Class, context, { ...shapes.ChannelSplitter, outputs, count: outputs });
};

class PannerNode extends AudioNode {
  constructor(context, options = undefined) {
    const place = open(new.target, arguments.length);
    const node = makeNode(new.target, contextFor(place, context), shapes.Panner, {
      model: "equalpower", distance: "inverse", refDistance: 1, maxDistance: 10000, rolloffFactor: 1, coneInnerAngle: 360, coneOuterAngle: 360, coneOuterGain: 0,
    });
    return settle(place, node, options, "panningModel", ...Object.keys(shapes.Panner.params), "distanceModel", ...Object.keys(numbers));
  }
  get panningModel() { return stateOf(this).model; }
  set panningModel(given) { if (["equalpower", "HRTF"].includes(`${given}`)) stateOf(this).model = `${given}`; }
  get positionX() { return stateOf(this).positionX; }
  get positionY() { return stateOf(this).positionY; }
  get positionZ() { return stateOf(this).positionZ; }
  get orientationX() { return stateOf(this).orientationX; }
  get orientationY() { return stateOf(this).orientationY; }
  get orientationZ() { return stateOf(this).orientationZ; }
  get distanceModel() { return stateOf(this).distance; }
  set distanceModel(given) { if (["linear", "inverse", "exponential"].includes(`${given}`)) stateOf(this).distance = `${given}`; }
  setOrientation(x, y, z) { place3(this, "setOrientation", "orientation", [x, y, z], arguments.length); }
  setPosition(x, y, z) { place3(this, "setPosition", "position", [x, y, z], arguments.length); }
}
// They are automations of now, which the value tells of in the next piece of sound.
function place3(node, method, name, values, count) {
  const place = `Failed to execute '${method}' on 'PannerNode': `, state = stateOf(node);
  need(place, 3, count);
  ["X", "Y", "Z"].forEach((axis, i) => state[name + axis].setValueAtTime(float(place, values[i]), state.context.time()));
}
const numbers = {
  refDistance: (v, place) => { if (v < 0) throw new RangeError(`${place}The refDistance provided (${v}) is less than the minimum bound (0).`); },
  maxDistance: (v, place) => { if (v <= 0) throw new RangeError(`${place}The maxDistance provided (${v}) is less than or equal to the minimum bound (0).`); },
  rolloffFactor: (v, place) => { if (v < 0) throw new RangeError(`${place}The rolloffFactor provided (${v}) is less than the minimum bound (0).`); },
  coneInnerAngle: () => {}, coneOuterAngle: () => {},
  coneOuterGain: (v, place) => { if (v < 0 || v > 1) throw fail("InvalidStateError", `${place}${range("coneOuterGain", v, 0, 1)}`); },
};
function numeric(Class, checks) {
  for (const [name, check] of Object.entries(checks)) {
    const member = {
      get [name]() { return stateOf(this)[name]; },
      set [name](given) { const place = setting(name, Class.name), value = double(place, given); check(value, place, stateOf(this)); stateOf(this)[name] = value; },
    };
    Object.defineProperty(Class.prototype, name, { ...Object.getOwnPropertyDescriptor(member, name), enumerable: true, configurable: true });
  }
}

// ---- those who listen -----------------------------------------------------------------------------------------------------------

class AnalyserNode extends AudioNode {
  constructor(context, options = undefined) {
    const place = open(new.target, arguments.length);
    const node = makeNode(new.target, contextFor(place, context), shapes.Analyser, { fft: 2048, minDecibels: -100, maxDecibels: -30, smoothingTimeConstant: 0.8 });
    return settle(place, node, options, "fftSize", "minDecibels", "maxDecibels", "smoothingTimeConstant");
  }
  get fftSize() { return stateOf(this).fft; }
  set fftSize(given) {
    const size = given >>> 0, place = setting("fftSize", "AnalyserNode");
    if (size < 32 || size > 32768) throw fail("IndexSizeError", `${place}${range("FFT size", size, 32, 32768)}`);
    if (size & (size - 1)) throw fail("IndexSizeError", `${place}The value provided (${size}) is not a power of two.`);
    stateOf(this).fft = size;
  }
  get frequencyBinCount() { return stateOf(this).fft / 2; }
  getByteFrequencyData(list) { list.fill(0, 0, this.frequencyBinCount); }
  getByteTimeDomainData(list) { list.fill(128, 0, this.fftSize); }
  getFloatFrequencyData(list) { list.fill(-Infinity, 0, this.frequencyBinCount); }
  getFloatTimeDomainData(list) { list.fill(0, 0, this.fftSize); }
}

class ScriptProcessorNode extends AudioNode {
  constructor() { refuse(new.target); }
  get bufferSize() { return stateOf(this).size; }
}

class MediaElementAudioSourceNode extends AudioNode {
  constructor(context, options) {
    const place = open(new.target, arguments.length), own = contextFor(place, context);
    if (options?.mediaElement === undefined) throw new TypeError(`${place}Failed to read the 'mediaElement' property from 'MediaElementAudioSourceOptions': Required member is undefined.`);
    return listenTo(place, own, options.mediaElement, new.target);
  }
  get mediaElement() { return stateOf(this).element; }
}
const heard = new WeakSet();
function listenTo(place, context, element, Class = MediaElementAudioSourceNode) {
  if (!(element instanceof HTMLMediaElement)) throw new TypeError(`${place}parameter 1 is not of type 'HTMLMediaElement'.`);
  if (heard.has(element)) throw fail("InvalidStateError", `${place}HTMLMediaElement already connected previously to a different MediaElementSourceNode.`);
  heard.add(element);
  return makeNode(Class, context, shapes.ElementSource, { element });
}

const streams = () => library("media_streams.js");
class MediaStreamAudioSourceNode extends AudioNode {
  constructor(context, options) {
    const place = open(new.target, arguments.length), own = contextFor(place, context);
    if (options?.mediaStream === undefined) throw new TypeError(`${place}Failed to read the 'mediaStream' property from 'MediaStreamAudioSourceOptions': Required member is undefined.`);
    return listenToStream(place, own, options.mediaStream, new.target);
  }
  get mediaStream() { return stateOf(this).stream; }
}
function listenToStream(place, context, stream, Class = MediaStreamAudioSourceNode) {
  if (!streams().isStream(stream)) throw new TypeError(`${place}parameter 1 is not of type 'MediaStream'.`);
  if (stream.getAudioTracks().length === 0) throw fail("InvalidStateError", `${place}MediaStream has no audio track`);
  return makeNode(Class, context, shapes.StreamSource, { stream });
}
class MediaStreamAudioDestinationNode extends AudioNode {
  constructor(context, options = undefined) {
    const place = open(new.target, arguments.length);
    return settle(place, makeNode(new.target, contextFor(place, context), shapes.StreamDestination, { stream: streams().soundStream() }), options);
  }
  get stream() { return stateOf(this).stream; }
}

class AudioWorkletNode extends AudioNode {
  constructor(context, name) {
    const place = open(new.target, arguments.length);
    contextFor(place, context);
    // `addModule` runs nothing, so there are no processors.
    throw fail("InvalidStateError", `${place}AudioWorkletNode cannot be created: AudioWorklet does not have a valid AudioWorkletGlobalScope. Load a script via audioWorklet.addModule() first.`);
  }
  get parameters() { return stateOf(this).parameters; }
  get port() { return stateOf(this).port; }
}

class PeriodicWave {
  constructor(context, options = undefined) {
    const place = open(new.target, arguments.length);
    contextFor(place, context);
    if (options?.real && options?.imag) checkWave(place, options.real, options.imag);
  }
}
function checkWave(place, real, imag) {
  for (const [name, list] of [["real", real], ["imaginary", imag]]) {
    if (list.length < 2) throw fail("IndexSizeError", `${place}The length of the ${name} array provided (${list.length}) is less than the minimum bound (2).`);
  }
  if (real.length !== imag.length) throw fail("IndexSizeError", `${place}length of real array (${real.length}) and length of imaginary array (${imag.length}) must match.`);
}

// ---- their members --------------------------------------------------------------------------------------------------------------

params(OscillatorNode, "frequency", "detune");
params(BiquadFilterNode, "frequency", "detune", "Q", "gain");
params(ConstantSourceNode, "offset");
params(GainNode, "gain");
params(DelayNode, "delayTime");
params(StereoPannerNode, "pan");
params(DynamicsCompressorNode, "attack", "release");
params(AudioBufferSourceNode, "playbackRate", "detune");
move(AudioBufferSourceNode, "loop", "loopStart", "loopEnd");
numeric(PannerNode, numbers);
const bin = (v, name, from, to) => `The ${name} provided (${v}) is ${from}`;
numeric(AnalyserNode, {
  minDecibels: (v, place, state) => { if (v >= state.maxDecibels) throw fail("IndexSizeError", `${place}${bin(v, "minDecibels", `greater than the maximum bound (${state.maxDecibels}).`)}`); },
  maxDecibels: (v, place, state) => { if (v <= state.minDecibels) throw fail("IndexSizeError", `${place}${bin(v, "maxDecibels", `less than the minimum bound (${state.minDecibels}).`)}`); },
  smoothingTimeConstant: (v, place) => { if (v < 0 || v > 1) throw fail("IndexSizeError", `${place}${range("smoothing value", v, 0, 1)}`); },
});
listen(ScriptProcessorNode, "audioprocess");
move(ScriptProcessorNode, "bufferSize");

const classes = {
  AudioScheduledSourceNode, OscillatorNode, AudioBufferSourceNode, ConstantSourceNode, AudioDestinationNode, GainNode, DelayNode, StereoPannerNode, DynamicsCompressorNode,
  BiquadFilterNode, IIRFilterNode, ConvolverNode, WaveShaperNode, ChannelMergerNode, ChannelSplitterNode, PannerNode, AnalyserNode, ScriptProcessorNode,
  MediaElementAudioSourceNode, MediaStreamAudioSourceNode, MediaStreamAudioDestinationNode, AudioWorkletNode, PeriodicWave,
};
expose(...Object.values(classes));
return { ...classes, shapes, useContexts, makeMerger, makeSplitter, makeFilter, listenTo, listenToStream, checkWave };
