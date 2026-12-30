// What pages ask about the browser and the device it is on: `navigator.userAgentData`, `navigator.virtualKeyboard`, and the
// events of an app that can be installed and of a device that moves, which nobody sends here but the page itself.
const { expose, refuse, makeTarget, need, listen, fail, double } = library("shape.js");
const { freeze } = Object;

// ---- client hints --------------------------------------------------------------------------------------------------------

const VERSION = "145.0.7632.6";
const names = ["Not:A-Brand", "HeadlessChrome", "Chromium"];
const brandsOf = (versions) => names.map((brand, i) => ({ brand, version: versions[i] }));
const agents = new WeakMap();

class NavigatorUAData {
  constructor() { refuse(new.target); }
  get brands() { return freeze(brandsOf(["99", "145", "145"])); }
  get mobile() { return agents.get(this).mobile; }
  get platform() { return agents.get(this).platform; }
  async getHighEntropyValues(hints) {
    need("Failed to execute 'getHighEntropyValues' on 'NavigatorUAData': ", 1, arguments.length);
    if (typeof hints !== "object" || !hints?.[Symbol.iterator]) {
      throw new TypeError("Failed to execute 'getHighEntropyValues' on 'NavigatorUAData': The provided value cannot be converted to a sequence.");
    }
    const { architecture, platformVersion } = agents.get(this);
    const known = {
      architecture, bitness: "64", formFactors: ["Desktop"], fullVersionList: brandsOf(["99.0.0.0", VERSION, VERSION]), model: "",
      platformVersion, uaFullVersion: VERSION, wow64: false,
    };
    const asked = new Set([...hints].map(String));
    const all = { ...this.toJSON(), ...Object.fromEntries(Object.entries(known).filter(([name]) => asked.has(name))) };
    return Object.fromEntries(Object.entries(all).sort(([a], [b]) => (a < b ? -1 : 1)));
  }
  toJSON() { return { brands: brandsOf(["99", "145", "145"]), mobile: this.mobile, platform: this.platform }; }
}

// Another object at each look, as in Chromium.
function agentData(userAgent, mobile, platform) {
  const made = Object.create(NavigatorUAData.prototype);
  agents.set(made, { mobile, platform, ...describe(userAgent) });
  return made;
}

// As Playwright reads them from the option `userAgent`.
function describe(userAgent) {
  const find = (pattern) => userAgent.match(pattern)?.[1];
  const phone = find(/Android (\d+(?:\.\d+)?(?:\.\d+)?)/) ?? find(/iPhone OS (\d+(?:_\d+)?)/) ?? find(/iPad; CPU OS (\d+(?:_\d+)?)/);
  const mac = phone ? undefined : find(/Mac OS X (\d+(?:_\d+)?(?:_\d+)?)/);
  const isArm = phone || userAgent.includes("ARM") || (mac && !userAgent.includes("Intel"));
  return { architecture: isArm ? "arm" : "x86", platformVersion: phone ?? mac ?? find(/Windows\D+(\d+(?:\.\d+)?(?:\.\d+)?)/) ?? "" };
}

// ---- the keyboard on the screen -----------------------------------------------------------------------------------------

const overlays = new WeakMap();

class VirtualKeyboard extends EventTarget {
  constructor() { refuse(new.target); }
  get boundingRect() { return new DOMRect(); }
  get overlaysContent() { return overlays.get(this) ?? false; }
  set overlaysContent(value) { overlays.set(this, !!value); }
  hide() {}
  show() {}
}
listen(VirtualKeyboard, "geometrychange");

let keyboard;
const keyboardOf = () => (keyboard ??= makeTarget(VirtualKeyboard));

// A machine that is always plugged in.
class BatteryManager extends EventTarget {
  constructor() { refuse(new.target); }
  get charging() { return true; }
  get chargingTime() { return 0; }
  get dischargingTime() { return Infinity; }
  get level() { return 1; }
}
listen(BatteryManager, "chargingchange", "chargingtimechange", "dischargingtimechange", "levelchange");

let battery;
const batteryOf = () => (battery ??= Promise.resolve(makeTarget(BatteryManager)));

// ---- apps ---------------------------------------------------------------------------------------------------------------------

class BeforeInstallPromptEvent extends Event {
  #platforms;
  #choice = new Promise(() => {});
  constructor(type, init) {
    need("Failed to construct 'BeforeInstallPromptEvent': ", 1, arguments.length);
    super(type, init);
    this.#platforms = [...(init?.platforms ?? [])].map(String);
  }
  get platforms() { return freeze([...this.#platforms]); }
  get userChoice() { return this.#choice; }
  async prompt() {
    throw fail("InvalidStateError", "Failed to execute 'prompt' on 'BeforeInstallPromptEvent': The prompt() method cannot be called.");
  }
}

const relatedApps = () => Promise.resolve([]);

// ---- how the device moves -------------------------------------------------------------------------------------------------

const isDictionary = (value) => value === null || typeof value === "object" || typeof value === "function";
const readings = new WeakMap();

// The numbers of a dictionary, each `null` when it isn't given.
function readNumbers(place, kind, given, names) {
  const found = {};
  for (const name of names) {
    const value = given?.[name];
    found[name] = value == null ? null : double(`${place}Failed to read the '${name}' property from '${kind}': `, value);
  }
  return found;
}

function readPart(place, init, name, Kind, names) {
  const given = init?.[name];
  if (given === undefined) return null;
  const at = `${place}Failed to read the '${name}' property from 'DeviceMotionEventInit': `;
  if (!isDictionary(given)) throw new TypeError(`${at}The provided value is not of type '${Kind.name}Init'.`);
  const made = Object.create(Kind.prototype);
  readings.set(made, readNumbers(at, `${Kind.name}Init`, given, names));
  return made;
}

class DeviceMotionEventAcceleration {
  constructor() { refuse(new.target); }
  get x() { return readings.get(this).x; }
  get y() { return readings.get(this).y; }
  get z() { return readings.get(this).z; }
}

class DeviceMotionEventRotationRate {
  constructor() { refuse(new.target); }
  get alpha() { return readings.get(this).alpha; }
  get beta() { return readings.get(this).beta; }
  get gamma() { return readings.get(this).gamma; }
}

class DeviceMotionEvent extends Event {
  #parts;
  constructor(type, init) {
    const place = "Failed to construct 'DeviceMotionEvent': ";
    need(place, 1, arguments.length);
    if (init !== undefined && !isDictionary(init)) throw new TypeError(`${place}The provided value is not of type 'DeviceMotionEventInit'.`);
    super(type, init);
    const interval = init?.interval;
    this.#parts = {
      acceleration: readPart(place, init, "acceleration", DeviceMotionEventAcceleration, ["x", "y", "z"]),
      gravity: readPart(place, init, "accelerationIncludingGravity", DeviceMotionEventAcceleration, ["x", "y", "z"]),
      interval: interval === undefined ? 0 : double(`${place}Failed to read the 'interval' property from 'DeviceMotionEventInit': `, interval),
      rate: readPart(place, init, "rotationRate", DeviceMotionEventRotationRate, ["alpha", "beta", "gamma"]),
    };
  }
  get acceleration() { return this.#parts.acceleration; }
  get accelerationIncludingGravity() { return this.#parts.gravity; }
  get rotationRate() { return this.#parts.rate; }
  get interval() { return this.#parts.interval; }
}

class DeviceOrientationEvent extends Event {
  #angles;
  #absolute;
  constructor(type, init) {
    const place = "Failed to construct 'DeviceOrientationEvent': ";
    need(place, 1, arguments.length);
    if (init !== undefined && !isDictionary(init)) throw new TypeError(`${place}The provided value is not of type 'DeviceOrientationEventInit'.`);
    super(type, init);
    this.#absolute = !!init?.absolute;
    this.#angles = readNumbers(place, "DeviceOrientationEventInit", init, ["alpha", "beta", "gamma"]);
  }
  get alpha() { return this.#angles.alpha; }
  get beta() { return this.#angles.beta; }
  get gamma() { return this.#angles.gamma; }
  get absolute() { return this.#absolute; }
}

const motionEvent = (turns) => (turns ? new DeviceOrientationEvent("") : new DeviceMotionEvent(""));

expose(NavigatorUAData, VirtualKeyboard, BeforeInstallPromptEvent, DeviceMotionEvent, DeviceMotionEventAcceleration);
expose(DeviceMotionEventRotationRate, DeviceOrientationEvent, BatteryManager);
return {
  NavigatorUAData, VirtualKeyboard, BeforeInstallPromptEvent, DeviceMotionEvent, DeviceMotionEventAcceleration, DeviceMotionEventRotationRate,
  DeviceOrientationEvent, motionEvent, agentData, keyboardOf, relatedApps,
  BatteryManager, batteryOf,
};
