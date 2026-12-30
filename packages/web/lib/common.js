// What the classes of the other files need to be like the browser's own, and promises that no script of the page can bend.

const { promise, resolve, reject, promiseOf, upon, then } = internals;
const { defineProperty, getOwnPropertyDescriptor } = Object;
const { ownKeys, apply } = Reflect;
const nothing = () => {};

// Members of a class are enumerable in the browser, and its objects have a name.
function expose(...classes) {
  for (const given of classes) {
    const name = given.name;
    for (const holder of [given, given.prototype]) {
      for (const key of ownKeys(holder)) {
        if (typeof key === "symbol" || key === "constructor" || key === "prototype" || key === "length" || key === "name") continue;
        const member = getOwnPropertyDescriptor(holder, key);
        member.enumerable = true;
        defineProperty(holder, key, member);
      }
    }
    // Bindings come before the constructor there.
    delete given.prototype.constructor;
    defineProperty(given.prototype, "constructor", { value: given, writable: true, configurable: true });
    defineProperty(given.prototype, Symbol.toStringTag, { value: name, configurable: true });
  }
}

const isObject = (v) => (typeof v === "object" && v !== null) || typeof v === "function";

// ---- the texts of errors --------------------------------------------------------------------------------------

const calling = (method, name) => `Failed to execute '${method}' on '${name}': `;
const making = (name) => `Failed to construct '${name}': `;
const reading = (member, name) => `Failed to read the '${member}' property from '${name}': `;

const illegal = () => new TypeError("Illegal invocation");

function need(place, count, given) {
  if (given < count) throw new TypeError(`${place}${count} argument${count === 1 ? "" : "s"} required, but only ${given} present.`);
}

// ---- what scripts give -------------------------------------------------------------------------------------------

// A dictionary: an object, or nothing at all.
function dictionary(place, name, value) {
  if (value === undefined || value === null) return {};
  if (!isObject(value)) throw new TypeError(`${place}The provided value is not of type '${name}'.`);
  return value;
}

// `[EnforceRange] unsigned long long`.
function whole(place, value) {
  const n = Math.trunc(Number(value));
  if (!Number.isFinite(n)) throw new TypeError(`${place}Value is ${Number.isNaN(n) ? "not of type 'unsigned long long'" : "infinite and not of type 'unsigned long long'"}.`);
  if (n < 0 || n > Number.MAX_SAFE_INTEGER) throw new TypeError(`${place}Value is outside the 'unsigned long long' value range.`);
  return n;
}

function choice(place, name, values, value) {
  const text = `${value}`;
  if (!values.includes(text)) throw new TypeError(`${place}The provided value '${text}' is not a valid enum value of type ${name}.`);
  return text;
}

// Streams of another frame and their chunks of bytes, as ones of here.
const here = (v) => (internals.isFar(v) ? library("far.js").toHere(v) : v);

// `AbortSignal` and those that extend it.
const isSignal = (v) => internals.classOf(v) === "AbortSignal";

function signalOf(place, value) {
  if (value !== undefined && !isSignal(value)) throw new TypeError(`${place}Failed to convert value to 'AbortSignal'.`);
  return value;
}

// ---- promises -------------------------------------------------------------------------------------------------------

function resolved(value) {
  const p = promise();
  resolve(p, value);
  return p;
}

function rejected(reason) {
  const p = promise();
  reject(p, reason);
  return p;
}

// Its rejection is nobody's business.
const handled = (p) => upon(p, nothing, nothing);

// What a function gives, as a promise.
function promised(f, self, args) {
  try {
    return promiseOf(apply(f, self, args));
  } catch (error) {
    return rejected(error);
  }
}

// ---- the clock on the wall ---------------------------------------------------------------------------------------

const Day = Date;

// `document.lastModified`: "12/28/2026 13:05:09".
function wallTime(ms) {
  const day = new Day(ms);
  const two = (n) => (n < 10 ? `0${n}` : `${n}`);
  const date = `${two(day.getMonth() + 1)}/${two(day.getDate())}/${day.getFullYear()}`;
  return `${date} ${two(day.getHours())}:${two(day.getMinutes())}:${two(day.getSeconds())}`;
}

return {
  wallTime, expose, isObject, calling, making, reading, illegal, need, dictionary, whole, choice, isSignal, signalOf, here,
  promise, resolve, reject, promiseOf, upon, then, resolved, rejected, handled, promised, nothing,
};
