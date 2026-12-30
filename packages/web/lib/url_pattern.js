// `URLPattern`: the URL Pattern standard, with the messages of Chromium. `url_pattern_parts.js` reads and writes the patterns.

const { expose, making, calling, need, dictionary, illegal } = library("common.js");
const { compile, tokenize, escapePattern, NAMES } = library("url_pattern_parts.js");

const SPECIAL = ["http", "https", "ws", "wss", "ftp", "file"];
const PORTS = { __proto__: null, http: "80", https: "443", ws: "80", wss: "443", ftp: "21" };

const { apply } = Reflect;
const exec = RegExp.prototype.exec;
const matches = (regexp, text) => apply(exec, regexp, [text]) !== null;

// ---- canonical forms ----------------------------------------------------------------------------------------------------

// Each throws for what can't be a part of an address.
function canonical(kind, scheme = "") {
  return (value) => {
    if (value === "") return "";
    const made = internals.urlPart(kind, value, scheme);
    if (made === null) throw new TypeError(`Invalid ${kind} '${value}'.`);
    return made;
  };
}

function pathnameFor(scheme) {
  return canonical(scheme === "" || SPECIAL.includes(scheme) ? "pathname" : "path");
}

// ---- a text of a whole pattern: "https://*.example.com/:id" --------------------------------------------------------------

class ConstructorString {
  constructor(text) {
    this.text = text;
    this.tokens = tokenize(text, false);
    this.found = {};
    this.start = 0;
    this.at = 0;
    this.step = 1;
    this.depth = 0;
    this.brackets = 0;
    this.isSpecial = false;
    this.state = "init";
  }

  parse() {
    for (; this.at < this.tokens.length; this.at += this.step) {
      this.step = 1;
      const token = this.tokens[this.at];
      if (token.type === "end") {
        if (this.state === "init") {
          this.rewind();
          if (this.isChar(this.at, "#")) this.change("hash", 1);
          else if (this.isSearchPrefix()) this.change("search", 1);
          else this.change("pathname", 0);
          continue;
        }
        if (this.state === "authority") {
          this.rewind("hostname");
          continue;
        }
        this.change("done", 0);
        break;
      }
      if (token.type === "open") {
        this.depth++;
        continue;
      }
      if (this.depth > 0) {
        if (token.type !== "close") continue;
        this.depth--;
      }
      this.look();
    }
    if (this.found.hostname !== undefined && this.found.port === undefined) this.found.port = "";
    return this.found;
  }

  look() {
    const is = (value) => this.isChar(this.at, value);
    switch (this.state) {
      case "init":
        if (is(":")) this.rewind("protocol");
        break;
      case "protocol":
        if (!is(":")) break;
        this.isSpecial = this.matchesSpecial();
        if (this.isChar(this.at + 1, "/") && this.isChar(this.at + 2, "/")) this.change("authority", 3);
        else this.change(this.isSpecial ? "authority" : "pathname", 1);
        break;
      case "authority":
        if (is("@")) this.rewind("username");
        else if (is("/") || this.isSearchPrefix() || is("#")) this.rewind("hostname");
        break;
      case "username":
        if (is(":")) this.change("password", 1);
        else if (is("@")) this.change("hostname", 1);
        break;
      case "password":
        if (is("@")) this.change("hostname", 1);
        break;
      case "hostname":
        if (is("[")) this.brackets++;
        else if (is("]")) this.brackets--;
        else if (is(":") && this.brackets === 0) this.change("port", 1);
        else this.lookForEnd(is);
        break;
      case "port":
        this.lookForEnd(is);
        break;
      case "pathname":
        if (this.isSearchPrefix()) this.change("search", 1);
        else if (is("#")) this.change("hash", 1);
        break;
      case "search":
        if (is("#")) this.change("hash", 1);
        break;
    }
  }

  lookForEnd(is) {
    if (is("/")) this.change("pathname", 0);
    else if (this.isSearchPrefix()) this.change("search", 1);
    else if (is("#")) this.change("hash", 1);
  }

  rewind(state = this.state) {
    this.at = this.start;
    this.step = 0;
    this.state = state;
  }

  change(state, skip) {
    const { state: old, found } = this;
    if (old !== "init" && old !== "authority") {
      found[old] = this.text.slice(this.token(this.start).index, this.tokens[this.at].index);
    }
    if (old !== "init" && state !== "done") {
      const order = ["protocol", "authority", "username", "password", "hostname", "port", "pathname", "search", "hash"];
      const from = order.indexOf(old);
      const to = order.indexOf(state);
      // What was passed over is empty rather than anything.
      if (from < 4 && to > 4) found.hostname ??= "";
      if (from < 6 && to > 6) found.pathname ??= this.isSpecial ? "/" : "";
      if (from < 7 && to > 7) found.search ??= "";
    }
    this.state = state;
    this.at += skip;
    this.start = this.at;
    this.step = 0;
  }

  token(at) {
    return at < this.tokens.length ? this.tokens[at] : this.tokens[this.tokens.length - 1];
  }

  // Whether a character stands there that means nothing in a pattern.
  isChar(at, value) {
    const token = this.token(at);
    return token.value === value && (token.type === "char" || token.type === "escaped-char" || token.type === "invalid-char");
  }

  isSearchPrefix() {
    if (this.isChar(this.at, "?")) return true;
    if (this.token(this.at).value !== "?") return false;
    if (this.at === 0) return true;
    // After those it is a modifier.
    return !["name", "regexp", "close", "asterisk"].includes(this.token(this.at - 1).type);
  }

  matchesSpecial() {
    const text = this.text.slice(this.token(this.start).index, this.tokens[this.at].index);
    const { regexp } = compile("protocol", text, canonical("protocol"), {});
    return SPECIAL.some((it) => matches(regexp, it));
  }
}

// ---- dictionaries ------------------------------------------------------------------------------------------------------------

const MEMBERS = ["baseURL", "hash", "hostname", "password", "pathname", "port", "protocol", "search", "username"];

const textOf = (v) => `${v}`.toWellFormed();

// A text, or the members that are there.
function readInput(value) {
  if (value !== undefined && value !== null && typeof value !== "object" && typeof value !== "function") return textOf(value);
  const read = {};
  for (const member of MEMBERS) {
    const given = value?.[member];
    if (given !== undefined) read[member] = textOf(given);
  }
  return read;
}

const strip = (text, prefix) => (text.startsWith(prefix) ? text.slice(1) : text);

function isAbsolute(path, isPattern) {
  if (path.startsWith("/")) return true;
  return isPattern && (path.startsWith("\\/") || path.startsWith("{/"));
}

// Fills in what the base address gives, and brings what isn't a pattern to its canonical form.
function complete(init, isPattern) {
  const found = {};
  let base = null;
  const of = (text) => (isPattern ? escapePattern(text) : text);
  const lacks = (...names) => names.every((it) => init[it] === undefined);
  if (init.baseURL !== undefined) {
    base = internals.urlParts(init.baseURL, null);
    if (base === null) throw new TypeError(`Invalid baseURL '${init.baseURL}'.`);
    if (lacks("protocol")) found.protocol = of(base.protocol);
    if (!isPattern && lacks("protocol", "hostname", "port", "username")) {
      found.username = base.username;
      if (lacks("password")) found.password = base.password;
    }
    if (lacks("protocol", "hostname")) found.hostname = of(base.hostname);
    if (lacks("protocol", "hostname", "port")) found.port = base.port;
    if (lacks("protocol", "hostname", "port", "pathname")) found.pathname = of(base.pathname);
    if (lacks("protocol", "hostname", "port", "pathname", "search")) found.search = of(base.search);
    if (lacks("protocol", "hostname", "port", "pathname", "search", "hash")) found.hash = of(base.hash);
  }
  const make = (kind, value, scheme) => (isPattern ? value : canonical(kind, scheme)(value));
  if (init.protocol !== undefined) {
    const text = init.protocol.endsWith(":") ? init.protocol.slice(0, -1) : init.protocol;
    found.protocol = make("protocol", text);
  }
  if (init.username !== undefined) found.username = make("username", init.username);
  if (init.password !== undefined) found.password = make("password", init.password);
  if (init.hostname !== undefined) found.hostname = make("hostname", init.hostname);
  const scheme = found.protocol ?? "";
  if (init.port !== undefined) found.port = make("port", init.port, scheme);
  if (init.pathname !== undefined) {
    let path = init.pathname;
    if (base !== null && !base.isOpaque && !isAbsolute(path, isPattern)) {
      const folder = of(base.pathname);
      const slash = folder.lastIndexOf("/");
      if (slash >= 0) path = folder.slice(0, slash + 1) + path;
    }
    found.pathname = isPattern ? path : pathnameFor(scheme)(path);
  }
  if (init.search !== undefined) found.search = make("search", strip(init.search, "?"));
  if (init.hash !== undefined) found.hash = make("hash", strip(init.hash, "#"));
  return found;
}

// ---- the class -----------------------------------------------------------------------------------------------------------------

const wrongBase = (base) => new TypeError(
  `Invalid second argument baseURL '${base}' provided with a URLPatternInit input. Use the URLPatternInit.baseURL property instead.`,
);

// Puts where it failed in front of the message.
function at(place, f) {
  try {
    return f();
  } catch (error) {
    if (error instanceof TypeError && !error.message.startsWith("Failed to")) error.message = place + error.message;
    throw error;
  }
}

let partsOf;
let compileParts;

class URLPattern {
  #parts;

  static {
    partsOf = (it) => (#parts in it ? it.#parts : null);
    compileParts = URLPattern.#compile;
  }

  constructor(...args) {
    const place = making("URLPattern");
    const input = readInput(args[0]);
    let base;
    let given = args[1];
    if (args.length > 2 || (given !== undefined && given !== null && typeof given !== "object" && typeof given !== "function")) {
      base = textOf(args[1]);
      given = args[2];
    }
    const ignoreCase = !!dictionary(place, "URLPatternOptions", given).ignoreCase;
    this.#parts = at(place, () => URLPattern.#compile(input, base, ignoreCase));
  }

  static #compile(input, base, ignoreCase) {
    let init = input;
    if (typeof input === "string") {
      init = new ConstructorString(input).parse();
      if (base === undefined && init.protocol === undefined) {
        throw new TypeError(`Relative constructor string '${input}' must have a base URL passed as the second argument.`);
      }
      if (base !== undefined) init.baseURL = base;
    } else if (base !== undefined) {
      throw wrongBase(base);
    }
    const texts = complete(init, true);
    if (PORTS[texts.protocol] !== undefined && texts.port === PORTS[texts.protocol]) texts.port = "";
    const parts = { __proto__: null };
    for (const name of NAMES) {
      let options = {};
      let encode = canonical(name);
      if (name === "hostname") {
        options = { delimiter: "." };
        if (/^(\[|\\\[|\{\[)/.test(texts.hostname ?? "")) encode = canonical("address");
      } else if (name === "pathname") {
        const isPath = SPECIAL.some((it) => matches(parts.protocol.regexp, it));
        if (isPath) options = { delimiter: "/", prefix: "/", ignoreCase };
        encode = canonical(isPath ? "pathname" : "path");
      } else if (name === "search" || name === "hash") {
        options = { ignoreCase };
      }
      parts[name] = compile(name, texts[name] ?? "*", encode, options);
    }
    return parts;
  }

  // What there is to match, or null.
  static #read(place, input, base) {
    const inputs = [input];
    if (typeof input === "string") {
      if (base !== undefined) inputs.push(base);
      const found = internals.urlParts(input, base ?? null);
      return found && { found, inputs };
    }
    if (base !== undefined) throw new TypeError(place + wrongBase(base).message);
    try {
      return { found: complete(input, false), inputs };
    } catch {
      return null;
    }
  }

  test(input = undefined, baseURL = undefined) {
    const parts = URLPattern.#of(this);
    const base = baseURL === undefined ? undefined : textOf(baseURL);
    const read = URLPattern.#read(calling("test", "URLPattern"), readInput(input), base);
    return read !== null && NAMES.every((name) => matches(parts[name].regexp, read.found[name] ?? ""));
  }

  exec(input = undefined, baseURL = undefined) {
    const parts = URLPattern.#of(this);
    const base = baseURL === undefined ? undefined : textOf(baseURL);
    const read = URLPattern.#read(calling("exec", "URLPattern"), readInput(input), base);
    if (read === null) return null;
    const made = { __proto__: null };
    for (const name of NAMES) {
      const { regexp, groups: names } = parts[name];
      const text = read.found[name] ?? "";
      const match = apply(exec, regexp, [text]);
      if (match === null) return null;
      const groups = {};
      for (let i = 0; i < names.length; i++) groups[names[i]] = match[i + 1];
      made[name] = { groups, input: text };
    }
    const { hash, hostname, password, pathname, port, protocol, search, username } = made;
    return { hash, hostname, inputs: read.inputs, password, pathname, port, protocol, search, username };
  }

  static #of(it) {
    if (!(#parts in it)) throw illegal();
    return it.#parts;
  }

  get protocol() { return URLPattern.#of(this).protocol.text; }
  get username() { return URLPattern.#of(this).username.text; }
  get password() { return URLPattern.#of(this).password.text; }
  get hostname() { return URLPattern.#of(this).hostname.text; }
  get port() { return URLPattern.#of(this).port.text; }
  get pathname() { return URLPattern.#of(this).pathname.text; }
  get search() { return URLPattern.#of(this).search.text; }
  get hash() { return URLPattern.#of(this).hash.text; }
  get hasRegExpGroups() { return Object.values(URLPattern.#of(this)).some((it) => it.hasRegExp); }
}

// `urlPattern` of a service worker's route, a pattern or what one is made of, as `flags/source` of each component.
const routeParts = (given, base, place) => at(place, () => {
  let parts = typeof given === "object" && given !== null ? partsOf(given) : null;
  if (parts === null) {
    const input = readInput(given);
    if (typeof input !== "string") input.baseURL ??= base;
    parts = compileParts(input, typeof input === "string" ? base : undefined, false);
  }
  const wrong = NAMES.filter((name) => parts[name].hasRegExp).map((name) => `${name} (${parts[name].text})`);
  if (wrong.length > 0) {
    throw new TypeError(`The pattern cannot contain regexp groups, but did in the following components: ${wrong.join(", ")}`);
  }
  return NAMES.map((name) => `${parts[name].regexp.flags}/${parts[name].regexp.source}`);
});

expose(URLPattern);
return { URLPattern, routeParts };
