// Trusted types: strings that a policy of the page made. Without a `require-trusted-types-for` in the page's policy nothing asks
// for them, and the places that take markup, scripts and addresses take them as their text.
const { expose, refuse, need } = library("shape.js");

const OURS = Symbol();
const illegal = () => new TypeError("Illegal invocation");

// ---- the strings ----------------------------------------------------------------------------------------------------------

const texts = new WeakMap();

function textOf(value, Class) {
  const it = texts.get(value);
  if (it?.Class !== Class) throw illegal();
  return it.text;
}

function trusted(Class, text) {
  const made = new Class(OURS);
  texts.set(made, { Class, text });
  return made;
}

class TrustedHTML {
  constructor(ours) { if (ours !== OURS) refuse(new.target); }
  toJSON() { return textOf(this, TrustedHTML); }
  toString() { return textOf(this, TrustedHTML); }
}

class TrustedScript {
  constructor(ours) { if (ours !== OURS) refuse(new.target); }
  toJSON() { return textOf(this, TrustedScript); }
  toString() { return textOf(this, TrustedScript); }
}

class TrustedScriptURL {
  constructor(ours) { if (ours !== OURS) refuse(new.target); }
  toJSON() { return textOf(this, TrustedScriptURL); }
  toString() { return textOf(this, TrustedScriptURL); }
}

// ---- policies ---------------------------------------------------------------------------------------------------------------

const policies = new WeakMap();
const MAKERS = ["createHTML", "createScript", "createScriptURL"];

function make(policy, name, Class, count, input, rest) {
  const it = policies.get(policy);
  if (!it) throw illegal();
  const place = `Failed to execute '${name}' on 'TrustedTypePolicy': `;
  need(place, 1, count);
  const maker = it.makers[name];
  if (!maker) throw new TypeError(`${place}Policy ${it.name}'s TrustedTypePolicyOptions did not specify a '${name}' member.`);
  const text = maker(`${input}`, ...rest);
  return trusted(Class, text === null || text === undefined ? "" : `${text}`);
}

class TrustedTypePolicy {
  constructor(ours) { if (ours !== OURS) refuse(new.target); }
  get name() {
    if (!policies.has(this)) throw illegal();
    return policies.get(this).name;
  }
  createHTML(input, ...rest) { return make(this, "createHTML", TrustedHTML, arguments.length, input, rest); }
  createScript(input, ...rest) { return make(this, "createScript", TrustedScript, arguments.length, input, rest); }
  createScriptURL(input, ...rest) { return make(this, "createScriptURL", TrustedScriptURL, arguments.length, input, rest); }
}

// ---- the factory --------------------------------------------------------------------------------------------------------------

const SVG = "http://www.w3.org/2000/svg";
const HTML = "http://www.w3.org/1999/xhtml";
const XLINK = "http://www.w3.org/1999/xlink";

// By element and name; `*` is any element.
const ATTRIBUTES = { "iframe srcdoc": "TrustedHTML", "embed src": "TrustedScriptURL", "object data": "TrustedScriptURL", "object codebase": "TrustedScriptURL", "script src": "TrustedScriptURL" };
const PROPERTIES = {
  "* innerHTML": "TrustedHTML", "* outerHTML": "TrustedHTML", "iframe srcdoc": "TrustedHTML", "embed src": "TrustedScriptURL",
  "object data": "TrustedScriptURL", "object codeBase": "TrustedScriptURL", "script src": "TrustedScriptURL",
  "script innerText": "TrustedScript", "script text": "TrustedScript", "script textContent": "TrustedScript",
};

const at = (table, tag, name) => (Object.hasOwn(table, `${tag} ${name}`) ? table[`${tag} ${name}`] : null);

let made;
let html;
let script;
let main = null;

function factory(value) {
  if (value !== made) throw illegal();
}

class TrustedTypePolicyFactory {
  constructor(ours) { if (ours !== OURS) refuse(new.target); }
  get emptyHTML() { factory(this); return (html ??= trusted(TrustedHTML, "")); }
  get emptyScript() { factory(this); return (script ??= trusted(TrustedScript, "")); }
  get defaultPolicy() { factory(this); return main; }
  createPolicy(name, options = undefined) {
    factory(this);
    const place = "Failed to execute 'createPolicy' on 'TrustedTypePolicyFactory': ";
    need(place, 1, arguments.length);
    name = `${name}`;
    if (options === null) options = undefined;
    if (options !== undefined && typeof options !== "object" && typeof options !== "function") throw new TypeError(`${place}The provided value is not of type 'TrustedTypePolicyOptions'.`);
    const makers = {};
    for (const maker of MAKERS) {
      const given = options?.[maker];
      if (given === undefined) continue;
      if (typeof given !== "function") throw new TypeError(`${place}Failed to read the '${maker}' property from 'TrustedTypePolicyOptions': The given value is not a function.`);
      makers[maker] = given;
    }
    if (name === "default" && main) throw new TypeError(`${place}Policy with name "default" already exists.`);
    const policy = new TrustedTypePolicy(OURS);
    policies.set(policy, { name, makers });
    if (name === "default") main = policy;
    return policy;
  }
  getAttributeType(tag, attribute, elementNamespace = "", attributeNamespace = "") {
    factory(this);
    need("Failed to execute 'getAttributeType' on 'TrustedTypePolicyFactory': ", 2, arguments.length);
    tag = `${tag}`.toLowerCase();
    attribute = `${attribute}`.toLowerCase();
    if (elementNamespace === SVG) return tag === "script" && attribute === "href" && (!attributeNamespace || attributeNamespace === XLINK) ? "TrustedScriptURL" : null;
    if ((elementNamespace && elementNamespace !== HTML) || attributeNamespace) return null;
    if (attribute.startsWith("on") && `on${attribute.slice(2)}` in window.HTMLElement.prototype) return "TrustedScript";
    return at(ATTRIBUTES, tag, attribute);
  }
  getPropertyType(tag, property, elementNamespace = "") {
    factory(this);
    need("Failed to execute 'getPropertyType' on 'TrustedTypePolicyFactory': ", 2, arguments.length);
    if (elementNamespace && elementNamespace !== HTML) return at(PROPERTIES, "*", `${property}`);
    return at(PROPERTIES, `${tag}`.toLowerCase(), `${property}`) ?? at(PROPERTIES, "*", `${property}`);
  }
  isHTML(value) { return is(this, "isHTML", TrustedHTML, arguments.length, value); }
  isScript(value) { return is(this, "isScript", TrustedScript, arguments.length, value); }
  isScriptURL(value) { return is(this, "isScriptURL", TrustedScriptURL, arguments.length, value); }
}

function is(self, name, Class, count, value) {
  factory(self);
  need(`Failed to execute '${name}' on 'TrustedTypePolicyFactory': `, 1, count);
  return texts.get(value)?.Class === Class;
}

for (const [Class, names] of [[TrustedTypePolicyFactory, ["createPolicy", "getAttributeType", "getPropertyType"]], [TrustedTypePolicy, MAKERS]]) {
  for (const name of names) Object.defineProperty(Class.prototype[name], "length", { value: name.startsWith("get") ? 2 : 1, configurable: true });
}

made = new TrustedTypePolicyFactory(OURS);
const classes = { TrustedHTML, TrustedScript, TrustedScriptURL, TrustedTypePolicy, TrustedTypePolicyFactory };
expose(...Object.values(classes));
return { ...classes, factory: () => made };
