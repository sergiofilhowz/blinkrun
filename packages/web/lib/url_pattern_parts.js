// The patterns of `URLPattern`'s components: from text to tokens, parts, a regular expression, and to text again.

const NAMES = ["protocol", "username", "password", "hostname", "port", "pathname", "search", "hash"];

const isStart = /^[$_\p{ID_Start}]$/u;
const isPart = /^[$_\u200C\u200D\p{ID_Continue}]$/u;
const { test } = RegExp.prototype;
const { apply } = Reflect;
const startsName = (c) => c !== undefined && apply(test, isStart, [c]);
const goesOnName = (c) => c !== undefined && apply(test, isPart, [c]);

const escapePattern = (text) => text.replace(/[+*?:{}()\\]/g, "\\$&");
const escapeRegExp = (text) => text.replace(/[.+*?^${}()[\]|/\\]/g, "\\$&");

const isDigit = (c) => c >= "0" && c <= "9";

// ---- tokens ------------------------------------------------------------------------------------------------------------------

// Not `isStrict`: what is wrong becomes a token of its own, and no error.
function tokenize(text, isStrict) {
  const tokens = [];
  let at = 0;
  const push = (type, index, value, next) => {
    tokens.push({ type, index, value });
    at = next;
  };
  const wrong = (message, index, next) => {
    if (isStrict) throw new TypeError(message);
    push("invalid-char", index, text.slice(index, next), next);
  };
  while (at < text.length) {
    const begin = at;
    const c = String.fromCodePoint(text.codePointAt(at));
    const next = begin + c.length;
    if (c === "*") push("asterisk", begin, c, next);
    else if (c === "+" || c === "?") push("modifier", begin, c, next);
    else if (c === "{") push("open", begin, c, next);
    else if (c === "}") push("close", begin, c, next);
    else if (c === "\\") {
      if (next === text.length) wrong(`Trailing escape character at index ${begin}.`, begin, next);
      else {
        const escaped = String.fromCodePoint(text.codePointAt(next));
        push("escaped-char", begin, escaped, next + escaped.length);
      }
    } else if (c === ":") {
      let end = next;
      for (; end < text.length; ) {
        const it = String.fromCodePoint(text.codePointAt(end));
        if (!(end === next ? startsName(it) : goesOnName(it))) break;
        end += it.length;
      }
      if (end === next) wrong(`Missing parameter name at index ${begin}.`, begin, next);
      else push("name", begin, text.slice(next, end), end);
    } else if (c === "(") {
      const { end, message } = endOfGroup(text, begin);
      if (message) wrong(message, begin, next);
      else push("regexp", begin, text.slice(next, end - 1), end);
    } else push("char", begin, c, next);
  }
  tokens.push({ type: "end", index: text.length, value: "" });
  return tokens;
}

// Where the regular expression after "(" ends, or what is wrong with it.
function endOfGroup(text, begin) {
  let depth = 1;
  let at = begin + 1;
  const foreign = () => {
    const code = text.codePointAt(at);
    return code > 127 && { message: `Invalid non-ASCII character 0x${code.toString(16)} at index ${at}.` };
  };
  for (; at < text.length; at++) {
    const wrong = foreign();
    if (wrong) return wrong;
    const c = text[at];
    if (at === begin + 1 && c === "?") return { message: `Regex cannot start with '?' at index ${at}` };
    if (c === "\\") {
      if (at === text.length - 1) return { message: `Trailing escape character at index ${at}.` };
      at++;
      const next = foreign();
      if (next) return next;
    } else if (c === ")") {
      if (--depth === 0) return at === begin + 1 ? { message: `Missing regex at index ${begin}.` } : { end: at + 1 };
    } else if (c === "(") {
      depth++;
      if (at === text.length - 1) return { message: `Unbalanced regex at index ${begin}.` };
      if (text[at + 1] !== "?") return { message: `Unnamed capturing groups are not allowed at index ${at + 1}.` };
    }
  }
  return { message: `Unbalanced regex at index ${begin}.` };
}

// ---- parts ----------------------------------------------------------------------------------------------------------------------

const SHOWN = {
  __proto__: null,
  open: "'{'", close: "'}'", regexp: "regex", name: "name", char: "character", "escaped-char": "escaped character",
  modifier: "modifier", asterisk: "asterisk", end: "end of pattern", "invalid-char": "invalid character",
};

// A part is { type: "text" | "regexp" | "segment" | "all", name, prefix, value, suffix, modifier }.
class Parser {
  constructor(text, encode, { delimiter = "", prefix = "" }) {
    this.tokens = tokenize(text, true);
    this.encode = encode;
    this.prefix = prefix;
    this.segment = segmentOf(delimiter);
    this.at = 0;
    this.parts = [];
    this.names = new Set();
    this.pending = "";
    this.number = 0;
  }

  take(type) {
    return this.tokens[this.at].type === type ? this.tokens[this.at++] : null;
  }

  need(type) {
    const token = this.take(type);
    if (token) return token;
    const found = this.tokens[this.at];
    throw new TypeError(`Unexpected ${SHOWN[found.type]} '${found.value}' at index ${found.index}, expected ${SHOWN[type]}.`);
  }

  takeGroup(name) {
    return this.take("regexp") ?? (name ? null : this.take("asterisk"));
  }

  takeModifier() {
    return this.take("modifier") ?? this.take("asterisk");
  }

  takeText() {
    let text = "";
    for (;;) {
      const token = this.take("char") ?? this.take("escaped-char");
      if (!token) return text;
      text += token.value;
    }
  }

  parse() {
    while (this.at < this.tokens.length) {
      const char = this.take("char");
      const name = this.take("name");
      const group = this.takeGroup(name);
      if (name || group) {
        let prefix = char ? char.value : "";
        if (prefix !== "" && prefix !== this.prefix) {
          this.pending += prefix;
          prefix = "";
        }
        this.endText();
        this.add(prefix, name, group, "", this.takeModifier());
        continue;
      }
      const fixed = char ?? this.take("escaped-char");
      if (fixed) {
        this.pending += fixed.value;
        continue;
      }
      if (this.take("open")) {
        const prefix = this.takeText();
        const inner = this.take("name");
        const regexp = this.takeGroup(inner);
        const suffix = this.takeText();
        this.need("close");
        this.add(prefix, inner, regexp, suffix, this.takeModifier());
        continue;
      }
      this.endText();
      this.need("end");
    }
    return this.parts;
  }

  endText() {
    if (this.pending === "") return;
    this.parts.push({ type: "text", name: "", prefix: "", value: this.encode(this.pending), suffix: "", modifier: "" });
    this.pending = "";
  }

  add(prefix, name, group, suffix, modifierToken) {
    const modifier = modifierToken ? modifierToken.value : "";
    if (!name && !group && modifier === "") {
      this.pending += prefix;
      return;
    }
    this.endText();
    if (!name && !group) {
      if (prefix !== "") this.parts.push({ type: "text", name: "", prefix: "", value: this.encode(prefix), suffix: "", modifier });
      return;
    }
    let type = "regexp";
    let value = !group ? this.segment : group.type === "asterisk" ? ".*" : group.value;
    if (value === this.segment) type = "segment";
    else if (value === ".*") type = "all";
    if (type !== "regexp") value = "";
    const called = name ? name.value : `${this.number++}`;
    if (this.names.has(called)) {
      throw new TypeError(`Duplicate group name '${called}' at index ${this.tokens[this.at].index}.`);
    }
    this.names.add(called);
    this.parts.push({ type, name: called, prefix: this.encode(prefix), value, suffix: this.encode(suffix), modifier });
  }
}

// As few characters as will do, up to the next delimiter.
const segmentOf = (delimiter) => `[^${escapeRegExp(delimiter)}]+?`;

// ---- a regular expression -----------------------------------------------------------------------------------------------------

function sourceOf(parts, segment) {
  let source = "^";
  const groups = [];
  for (const { type, name, prefix, value, suffix, modifier } of parts) {
    if (type === "text") {
      source += modifier === "" ? escapeRegExp(value) : `(?:${escapeRegExp(value)})${modifier}`;
      continue;
    }
    groups.push(name);
    const inner = type === "segment" ? segment : type === "all" ? ".*" : value;
    const repeats = modifier === "+" || modifier === "*";
    if (prefix === "" && suffix === "") {
      source += repeats ? `((?:${inner})${modifier})` : `(${inner})${modifier}`;
      continue;
    }
    const before = escapeRegExp(prefix);
    const after = escapeRegExp(suffix);
    if (repeats) source += `(?:${before}((?:${inner})(?:${after}${before}(?:${inner}))*)${after})${modifier === "*" ? "?" : ""}`;
    else source += `(?:${before}(${inner})${after})${modifier}`;
  }
  return { source: `${source}$`, groups };
}

// ---- text -------------------------------------------------------------------------------------------------------------------------

function textOf(parts, segment, usual) {
  let text = "";
  for (let i = 0; i < parts.length; i++) {
    const part = parts[i];
    const { type, name, prefix, suffix, modifier } = part;
    if (type === "text") {
      text += modifier === "" ? escapePattern(part.value) : `{${escapePattern(part.value)}}${modifier}`;
      continue;
    }
    const before = parts[i - 1];
    const after = parts[i + 1];
    const isNamed = !isDigit(name[0]);
    let grouped = suffix !== "" || (prefix !== "" && prefix !== usual);
    if (!grouped && isNamed && type === "segment" && modifier === "" && after && after.prefix === "" && after.suffix === "") {
      // The name would go on in what follows.
      grouped = after.type === "text" ? goesOnName(firstOf(after.value)) : isDigit(after.name[0]);
    }
    if (!grouped && prefix === "" && usual !== "" && before?.type === "text" && before.value.endsWith(usual)) grouped = true;
    if (grouped) text += "{";
    text += escapePattern(prefix);
    if (isNamed) text += `:${name}`;
    if (type === "regexp") text += `(${part.value})`;
    else if (type === "segment") {
      if (!isNamed) text += `(${segment})`;
    } else if (!isNamed && (!before || before.type === "text" || before.modifier !== "" || grouped || prefix !== "")) text += "*";
    else text += "(.*)";
    if (type === "segment" && isNamed && suffix !== "" && goesOnName(firstOf(suffix))) text += "\\";
    text += escapePattern(suffix);
    if (grouped) text += "}";
    text += modifier;
  }
  return text;
}

const firstOf = (text) => String.fromCodePoint(text.codePointAt(0));

// ---- a component --------------------------------------------------------------------------------------------------------------------

function compile(name, text, encode, options) {
  try {
    const parts = new Parser(text, encode, options).parse();
    const segment = segmentOf(options.delimiter ?? "");
    const flags = options.ignoreCase ? "vi" : "v";
    for (const part of parts) {
      if (part.type !== "regexp") continue;
      try {
        new RegExp(part.value, flags);
      } catch {
        throw new TypeError(`Custom regular expression group '${part.value}' is invalid.`);
      }
    }
    const { source, groups } = sourceOf(parts, segment);
    return {
      regexp: new RegExp(source, flags),
      groups,
      text: textOf(parts, segment, options.prefix ?? ""),
      hasRegExp: parts.some((it) => it.type === "regexp"),
    };
  } catch (error) {
    if (error instanceof TypeError) error.message = `Invalid ${name} pattern '${text}'. ${error.message}`;
    throw error;
  }
}

return { compile, tokenize, escapePattern, NAMES };
