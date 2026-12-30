// What the nodes of Web Audio have in common: their base class, parameters with their schedules, and buffers. Nothing is ever heard:
// contexts keep the time, schedules tell their values, sources end when they would.
const { expose, refuse, makeTarget, need, float, double, choice, fail } = library("shape.js");
const { EventTarget } = window;

const MOST = 3.4028234663852886e38;
const RATES = ["a-rate", "k-rate"];
const states = new WeakMap();
const stateOf = (value) => {
  const state = states.get(value);
  if (!state) throw new TypeError("Illegal invocation");
  return state;
};
const range = (what, value, from, to, open = "[", end = "]") => `The ${what} provided (${value}) is outside the range ${open}${from}, ${to}${end}.`;

// ---- parameters ------------------------------------------------------------------------------------------------------------

class AudioParam {
  constructor() { refuse(new.target); }
  get value() {
    const state = stateOf(this);
    if (state.events.length === 0) return Math.fround(bound(state, state.value));
    // What isn't heard isn't worked out: its schedule stands still. And the 128 samples under way don't know what came meanwhile.
    const now = state.context.time(), known = now - 128 / state.context.rate;
    return valueAt({ ...state, events: isHeard(state.node) ? state.events.filter((event) => event.added < known) : [] }, now);
  }
  set value(given) {
    const value = float("Failed to set the 'value' property on 'AudioParam': ", given), state = stateOf(this);
    state.events = state.events.filter((event) => event.time > state.context.time());
    state.value = bound(state, value);
  }
  get automationRate() { return stateOf(this).rate; }
  set automationRate(given) {
    const state = stateOf(this);
    if (!RATES.includes(`${given}`)) return;
    if (state.isFixed && `${given}` !== state.rate) throw fail("InvalidStateError", `Failed to set the 'automationRate' property on 'AudioParam': ${state.label}.automationRate is fixed and cannot be changed to "${given}"`);
    state.rate = `${given}`;
  }
  get defaultValue() { return stateOf(this).standard; }
  get minValue() { return stateOf(this).least; }
  get maxValue() { return stateOf(this).most; }
  cancelAndHoldAtTime(time) {
    const state = stateOf(this), at = timeOf("cancelAndHoldAtTime", time, arguments.length, 1), value = valueAt(state, at);
    state.events = [...state.events.filter((event) => event.time < at), { kind: "value", value, time: at, added: state.context.time() }];
    return this;
  }
  cancelScheduledValues(time) {
    const state = stateOf(this), at = timeOf("cancelScheduledValues", time, arguments.length, 1);
    state.events = state.events.filter((event) => event.time < at);
    return this;
  }
  exponentialRampToValueAtTime(value, time) {
    const place = placeOf("exponentialRampToValueAtTime");
    need(place, 2, arguments.length);
    const to = float(place, value);
    if (Math.abs(to) < 1.401298464324817e-45) throw new RangeError(`${place}The float target value provided (${to}) should not be in the range (-1.40130e-45, 1.40130e-45).`);
    return schedule(this, "exponentialRampToValueAtTime", { kind: "power", value: to, time });
  }
  linearRampToValueAtTime(value, time) {
    need(placeOf("linearRampToValueAtTime"), 2, arguments.length);
    return schedule(this, "linearRampToValueAtTime", { kind: "line", value: float(placeOf("linearRampToValueAtTime"), value), time });
  }
  setTargetAtTime(target, time, constant) {
    const place = placeOf("setTargetAtTime");
    need(place, 3, arguments.length);
    const value = float(place, target), at = double(place, time), pace = float(place, constant);
    if (pace < 0) throw new RangeError(`${place}Time constant must be a finite non-negative number: ${pace}`);
    return schedule(this, "setTargetAtTime", { kind: "target", value, time: at, pace });
  }
  setValueAtTime(value, time) {
    need(placeOf("setValueAtTime"), 2, arguments.length);
    return schedule(this, "setValueAtTime", { kind: "value", value: float(placeOf("setValueAtTime"), value), time });
  }
  setValueCurveAtTime(values, time, duration) {
    const place = placeOf("setValueCurveAtTime");
    need(place, 3, arguments.length);
    const curve = Float32Array.from(values);
    if (curve.length < 2) throw fail("InvalidStateError", `${place}The curve length provided (${curve.length}) is less than the minimum bound (2).`);
    const span = double(place, duration);
    if (span <= 0) throw new RangeError(`${place}Duration must be a finite positive number: ${span}`);
    return schedule(this, "setValueCurveAtTime", { kind: "curve", value: curve.at(-1), curve, time, span });
  }
}

const placeOf = (name) => `Failed to execute '${name}' on 'AudioParam': `;

function timeOf(name, given, count, least) {
  need(placeOf(name), least, count);
  const time = double(placeOf(name), given);
  if (time < 0) throw new RangeError(`${placeOf(name)}Time must be a finite non-negative number: ${time}`);
  return time;
}

const spell = (name, event) => `${name}(${event.kind === "curve" ? "..." : event.value}, ${event.time}${event.kind === "target" ? `, ${event.pace}` : event.kind === "curve" ? `, ${event.span}` : ""})`;

function schedule(param, name, event) {
  const state = stateOf(param);
  event.time = timeOf(name, event.time, 1, 1);
  event.name = name;
  event.added = state.context.time();
  for (const other of state.events) {
    const isInside = other.kind === "curve" && event.time > other.time && event.time < other.time + other.span;
    const holds = event.kind === "curve" && other.time > event.time && other.time < event.time + event.span;
    if (isInside || holds) throw fail("NotSupportedError", `${placeOf(name)}${spell(name, event)} overlaps ${spell(other.name, other)}`);
  }
  const at = state.events.findIndex((other) => other.time > event.time);
  state.events.splice(at < 0 ? state.events.length : at, 0, event);
  return param;
}

const bound = (state, value) => Math.min(Math.max(value, state.least), state.most);

// Whether what a node gives gets to somebody who asks for it. An analyser and its like ask by themselves.
const ASKS = ["Destination", "Analyser", "MediaStreamAudioDestination"];
function isHeard(node, seen = new Set()) {
  if (!node || ASKS.includes(node.kind)) return true;
  if (seen.has(node)) return false;
  seen.add(node);
  return node.links.some(({ to }) => { const other = states.get(to); return other.links ? isHeard(other, seen) : other.node && isHeard(other.node, seen); });
}

function valueAt(state, now) {
  let value = state.value, since = 0;
  for (let i = 0; i < state.events.length; i++) {
    const event = state.events[i];
    if (event.time > now) {
      const share = (now - since) / (event.time - since);
      if (event.kind === "line") value += (event.value - value) * share;
      else if (event.kind === "power" && value * event.value > 0) value *= (event.value / value) ** share;
      break;
    }
    const until = Math.min(now, state.events[i + 1]?.time ?? now);
    if (event.kind === "target") value = event.pace === 0 ? event.value : event.value + (value - event.value) * Math.exp((event.time - until) / event.pace);
    else if (event.kind === "curve" && now < event.time + event.span) {
      const place = ((now - event.time) / event.span) * (event.curve.length - 1), left = Math.floor(place);
      value = event.curve[left] + (event.curve[Math.min(left + 1, event.curve.length - 1)] - event.curve[left]) * (place - left);
    } else value = event.value;
    since = event.kind === "target" ? until : event.time + (event.span ?? 0);
  }
  return Math.fround(bound(state, value));
}

function makeParam(context, label, [standard, least = -MOST, most = MOST, rate = "a-rate", isFixed = false]) {
  const made = Object.create(AudioParam.prototype), value = Math.fround(standard);
  states.set(made, { context, label, standard: value, value, least, most, rate, isFixed, events: [] });
  return made;
}

// ---- buffers -------------------------------------------------------------------------------------------------------------------

class AudioBuffer {
  constructor(options) {
    const place = "Failed to construct 'AudioBuffer': ";
    need(place, 1, arguments.length);
    for (const name of ["length", "sampleRate"]) {
      if (options?.[name] === undefined) throw new TypeError(`${place}Failed to read the '${name}' property from 'AudioBufferOptions': Required member is undefined.`);
    }
    states.set(this, bufferState(place, options.numberOfChannels ?? 1, options.length, options.sampleRate));
  }
  get length() { return stateOf(this).length; }
  get duration() { return stateOf(this).length / stateOf(this).rate; }
  get sampleRate() { return stateOf(this).rate; }
  get numberOfChannels() { return stateOf(this).channels.length; }
  copyFromChannel(to, channel, start = 0) {
    need("Failed to execute 'copyFromChannel' on 'AudioBuffer': ", 2, arguments.length);
    to.set(channelOf(this, "copyFromChannel", channel).subarray(start, start + to.length));
  }
  copyToChannel(from, channel, start = 0) {
    need("Failed to execute 'copyToChannel' on 'AudioBuffer': ", 2, arguments.length);
    const own = channelOf(this, "copyToChannel", channel);
    if (start < own.length) own.set(from.subarray(0, own.length - start), start);
  }
  getChannelData(channel) {
    need("Failed to execute 'getChannelData' on 'AudioBuffer': ", 1, arguments.length);
    return channelOf(this, "getChannelData", channel);
  }
}

function channelOf(buffer, name, given) {
  const { channels } = stateOf(buffer), at = given >>> 0;
  if (at >= channels.length) throw fail("IndexSizeError", `Failed to execute '${name}' on 'AudioBuffer': channel index (${at}) exceeds number of channels (${channels.length})`);
  return channels[at];
}

function bufferState(place, count, frames, rate) {
  const channels = count >>> 0, length = frames >>> 0, pace = float(place, rate);
  if (channels < 1 || channels > 32) throw fail("NotSupportedError", `${place}${range("number of channels", channels, 1, 32)}`);
  if (pace < 3000 || pace > 768000) throw fail("NotSupportedError", `${place}${range("sample rate", pace, 3000, 768000)}`);
  if (length === 0) throw fail("NotSupportedError", `${place}The number of frames provided (0) is less than or equal to the minimum bound (0).`);
  return { length, rate: pace, channels: Array.from({ length: channels }, () => new Float32Array(length)) };
}

function makeBuffer(place, ...rest) {
  const made = Object.create(AudioBuffer.prototype);
  states.set(made, bufferState(place, ...rest));
  return made;
}

const isBuffer = (value) => !!states.get(value)?.channels;

// ---- nodes ---------------------------------------------------------------------------------------------------------------------

const MODES = ["max", "clamped-max", "explicit"];
const nodePlace = (name) => `Failed to set the '${name}' property on 'AudioNode': `;

class AudioNode extends EventTarget {
  constructor() { refuse(new.target); }
  get context() { return stateOf(this).context.object; }
  get numberOfInputs() { return stateOf(this).inputs; }
  get numberOfOutputs() { return stateOf(this).outputs; }
  get channelCount() { return stateOf(this).count; }
  set channelCount(given) {
    const state = stateOf(this), count = given >>> 0, { kind, limits } = state, place = nodePlace("channelCount");
    if (limits === "fixed") {
      if (count !== state.count) throw fail("InvalidStateError", `${place}${kind}: channelCount cannot be changed from ${state.count}`);
    } else if (limits === "output") {
      if (count < 1 || count > 2) throw fail("IndexSizeError", `${place}${range("channel count", count, 1, 2)}`);
    } else if (limits === "stereo") {
      if (count < 1 || count > 2) throw fail("NotSupportedError", `${place}${range("channelCount", count, 1, 2)}`);
    } else if (count < 1 || count > 32) throw fail("NotSupportedError", `${place}${range("channel count", count, 1, 32)}`);
    state.count = count;
  }
  get channelCountMode() { return stateOf(this).mode; }
  set channelCountMode(given) {
    const state = stateOf(this), mode = `${given}`, place = nodePlace("channelCountMode");
    if (!MODES.includes(mode)) return;
    if (state.limits === "stereo" && mode === "max") throw fail("NotSupportedError", `${place}${state.kind}: 'max' is not allowed`);
    if (state.limits === "fixed" && mode !== state.mode) throw fail("InvalidStateError", `${place}${state.kind}: channelCountMode cannot be changed from '${state.mode}'`);
    state.mode = mode;
  }
  get channelInterpretation() { return stateOf(this).view; }
  set channelInterpretation(given) { if (["speakers", "discrete"].includes(`${given}`)) stateOf(this).view = `${given}`; }
  connect(to, output = 0, input = 0) {
    const place = "Failed to execute 'connect' on 'AudioNode': ", state = stateOf(this), other = states.get(to);
    need(place, 1, arguments.length);
    if (!other || other.channels) throw new TypeError(`${place}Overload resolution failed.`);
    if (other.context !== state.context) throw fail(other.links ? "InvalidAccessError" : "SyntaxError", `${place}cannot connect to an ${other.links ? "AudioNode" : "AudioParam"} belonging to a different audio context.`);
    if (output >= state.outputs) throw fail("IndexSizeError", `${place}output index (${output}) exceeds number of outputs (${state.outputs}).`);
    if (other.links && input >= other.inputs) throw fail("IndexSizeError", `${place}input index (${input}) exceeds number of inputs (${other.inputs}).`);
    if (!state.links.some((link) => link.to === to && link.output === output && link.input === input)) state.links.push({ to, output, input });
    return other.links ? to : undefined;
  }
  disconnect(to = undefined, output = undefined, input = undefined) {
    const place = "Failed to execute 'disconnect' on 'AudioNode': ", state = stateOf(this);
    if (to === undefined) {
      state.links = [];
      return;
    }
    if (typeof to === "number") {
      if (to < 0 || to >= state.outputs) throw fail("IndexSizeError", `${place}The output index provided (${to}) is outside the range [0, ${state.outputs - 1}].`);
      state.links = state.links.filter((link) => link.output !== to);
      return;
    }
    const kept = state.links.filter((link) => link.to !== to || (output !== undefined && link.output !== output) || (input !== undefined && link.input !== input));
    if (kept.length === state.links.length) throw fail("InvalidAccessError", `${place}the given destination is not connected.`);
    state.links = kept;
  }
}

// `shape` is a line of the table in audio_nodes.js.
function makeNode(Class, context, shape, extra) {
  const made = makeTarget(Class);
  const { kind, inputs = 1, outputs = 1, count = 2, mode = "max", view = "speakers", limits, params = {} } = shape;
  const state = { object: made, context, kind, inputs, outputs, count, mode, view, limits, links: [], ...extra };
  for (const name of Object.keys(params)) {
    state[name] = makeParam(context, `${kind}.${name}`, params[name](context, extra ?? {}));
    states.get(state[name]).node = state;
  }
  states.set(made, state);
  return made;
}

expose(AudioParam, AudioBuffer, AudioNode);
return { AudioParam, AudioBuffer, AudioNode, MOST, states, stateOf, range, makeParam, makeBuffer, isBuffer, makeNode };
