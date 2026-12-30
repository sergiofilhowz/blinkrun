// What the classes of the files of media and audio need to be like the browser's own.
const { defineProperty, getOwnPropertyDescriptor } = Object;
const { ownKeys, construct } = Reflect;
const { Event, EventTarget, DOMException } = window;

// Members of a class are enumerable in the browser, its attributes come before its methods, and its objects have a name.
function expose(...classes) {
  for (const given of classes) {
    for (const holder of [given, given.prototype]) {
      const own = holder === given ? ["prototype", "length", "name"] : ["constructor"];
      const members = ownKeys(holder).filter((key) => typeof key === "string" && !own.includes(key))
        .map((key) => [key, getOwnPropertyDescriptor(holder, key)]);
      for (const [key] of members) delete holder[key];
      for (const isMethod of [false, true]) {
        for (const [key, member] of members) if ("value" in member === isMethod) defineProperty(holder, key, { ...member, enumerable: true });
      }
    }
    delete given.prototype.constructor;
    defineProperty(given.prototype, "constructor", { value: given, writable: true, configurable: true });
    defineProperty(given.prototype, Symbol.toStringTag, { value: given.name, configurable: true });
  }
}

// Puts members behind the others.
function move(Class, ...names) {
  for (const name of names) {
    const member = getOwnPropertyDescriptor(Class.prototype, name);
    delete Class.prototype[name];
    defineProperty(Class.prototype, name, member);
  }
}

const refuse = (Class) => { throw new TypeError(`Failed to construct '${Class.name}': Illegal constructor`); };

// An object of a class whose constructor pages can't call.
const makeTarget = (Class) => construct(EventTarget, [], Class);

function need(place, count, given) {
  if (given < count) throw new TypeError(`${place}${count} argument${count === 1 ? "" : "s"} required, but only ${given} present.`);
}

// ---- handlers -----------------------------------------------------------------------------------------------------------

const handlers = new WeakMap();

// `onchange` and its like, for the types that are named.
function listen(Class, ...types) {
  for (const type of types) {
    const name = `on${type}`;
    const reads = { get [name]() { return handlers.get(this)?.[type]?.given ?? null; } };
    const writes = {
      set [name](given) {
        let own = handlers.get(this);
        if (!own) handlers.set(this, own = {});
        const value = typeof given === "function" || (typeof given === "object" && given) ? given : null;
        if (own[type]) {
          own[type].given = value;
          return;
        }
        if (!value) return;
        const kept = own[type] = { given: value };
        this.addEventListener(type, function (event) {
          if (typeof kept.given === "function" && kept.given.call(this, event) === false) event.preventDefault();
        });
      },
    };
    defineProperty(Class.prototype, name, {
      get: getOwnPropertyDescriptor(reads, name).get, set: getOwnPropertyDescriptor(writes, name).set, enumerable: true, configurable: true,
    });
  }
}

const fire = (target, event) => internals.dispatch(target, typeof event === "string" ? new Event(event) : event);
const fireLater = (target, event) => internals.later(() => fire(target, event));

// ---- values ----------------------------------------------------------------------------------------------------------------

function float(place, value) {
  const n = Number(value);
  if (!Number.isFinite(Math.fround(n))) throw new TypeError(`${place}The provided float value is non-finite.`);
  return Math.fround(n);
}

function double(place, value) {
  const n = Number(value);
  if (!Number.isFinite(n)) throw new TypeError(`${place}The provided double value is non-finite.`);
  return n;
}

function choice(place, name, values, value) {
  const text = `${value}`;
  if (!values.includes(text)) throw new TypeError(`${place}The provided value '${text}' is not a valid enum value of type ${name}.`);
  return text;
}

const fail = (name, message) => new DOMException(message, name);

return { expose, move, refuse, makeTarget, need, listen, fire, fireLater, float, double, choice, fail };
