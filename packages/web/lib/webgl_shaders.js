// Reads shaders as far as a page can ask about them: which uniforms, attributes and blocks a program has, and whether it is one
// at all. Nothing is made to run.

// By the name of the type: its number, what its components are (f, i, u, b or s for samplers), columns, rows.
const types = {};
for (const [name, number, kind, columns = 1, rows = 1] of [
  ["float", 5126, "f"], ["vec2", 35664, "f", 1, 2], ["vec3", 35665, "f", 1, 3], ["vec4", 35666, "f", 1, 4],
  ["int", 5124, "i"], ["ivec2", 35667, "i", 1, 2], ["ivec3", 35668, "i", 1, 3], ["ivec4", 35669, "i", 1, 4],
  ["bool", 35670, "b"], ["bvec2", 35671, "b", 1, 2], ["bvec3", 35672, "b", 1, 3], ["bvec4", 35673, "b", 1, 4],
  ["uint", 5125, "u"], ["uvec2", 36294, "u", 1, 2], ["uvec3", 36295, "u", 1, 3], ["uvec4", 36296, "u", 1, 4],
  ["mat2", 35674, "f", 2, 2], ["mat3", 35675, "f", 3, 3], ["mat4", 35676, "f", 4, 4],
  ["mat2x2", 35674, "f", 2, 2], ["mat3x3", 35675, "f", 3, 3], ["mat4x4", 35676, "f", 4, 4],
  ["mat2x3", 35685, "f", 2, 3], ["mat2x4", 35686, "f", 2, 4], ["mat3x2", 35687, "f", 3, 2],
  ["mat3x4", 35688, "f", 3, 4], ["mat4x2", 35689, "f", 4, 2], ["mat4x3", 35690, "f", 4, 3],
  ["sampler2D", 35678, "s"], ["sampler3D", 35679, "s"], ["samplerCube", 35680, "s"], ["sampler2DShadow", 35682, "s"],
  ["sampler2DArray", 36289, "s"], ["sampler2DArrayShadow", 36292, "s"], ["samplerCubeShadow", 36293, "s"],
  ["isampler2D", 36298, "s"], ["isampler3D", 36299, "s"], ["isamplerCube", 36300, "s"], ["isampler2DArray", 36303, "s"],
  ["usampler2D", 36306, "s"], ["usampler3D", 36307, "s"], ["usamplerCube", 36308, "s"], ["usampler2DArray", 36311, "s"],
]) types[name] = { name, number, kind, columns, rows };

const TOKENS = /[A-Za-z_]\w*|\d[\w.]*|\.\d\w*|&&|\|\||[=!<>]=|<<|>>|\S/g;
const words = (text) => text.match(TOKENS) ?? [];
const isName = (token) => /^[A-Za-z_]/.test(token);

class Refusal extends Error {}

// ---- expressions of whole numbers, of `#if` and of the sizes of arrays ------------------------------------------------

const ORDER = [["||"], ["&&"], ["|"], ["^"], ["&"], ["==", "!="], ["<", ">", "<=", ">="], ["<<", ">>"], ["+", "-"], ["*", "/", "%"]];

function calculate(tokens, valueOf) {
  let at = 0;
  const one = () => {
    const token = tokens[at++];
    if (token === undefined) throw new Refusal("syntax error");
    if (token === "(") {
      const value = level(0);
      if (tokens[at++] !== ")") throw new Refusal("syntax error");
      return value;
    }
    if (token === "-") return -one();
    if (token === "+") return one();
    if (token === "!") return one() ? 0 : 1;
    if (token === "~") return ~one();
    if (isName(token)) return valueOf(token);
    return parseInt(token) || 0;
  };
  const level = (n) => {
    if (n === ORDER.length) return one();
    let left = level(n + 1);
    while (ORDER[n].includes(tokens[at])) {
      const sign = tokens[at++], right = level(n + 1);
      switch (sign) {
        case "||": left = left || right ? 1 : 0; break;
        case "&&": left = left && right ? 1 : 0; break;
        case "|": left |= right; break;
        case "^": left ^= right; break;
        case "&": left &= right; break;
        case "==": left = left === right ? 1 : 0; break;
        case "!=": left = left !== right ? 1 : 0; break;
        case "<": left = left < right ? 1 : 0; break;
        case ">": left = left > right ? 1 : 0; break;
        case "<=": left = left <= right ? 1 : 0; break;
        case ">=": left = left >= right ? 1 : 0; break;
        case "<<": left <<= right; break;
        case ">>": left >>= right; break;
        case "+": left += right; break;
        case "-": left -= right; break;
        case "*": left *= right; break;
        case "/": left = Math.trunc(left / right) || 0; break;
        case "%": left = left % right || 0; break;
      }
    }
    return left;
  };
  return level(0);
}

// ---- the preprocessor -------------------------------------------------------------------------------------------------

function expand(tokens, macros, busy = []) {
  const out = [];
  for (let i = 0; i < tokens.length; i++) {
    const macro = macros.get(tokens[i]);
    if (!macro || busy.includes(tokens[i])) {
      out.push(tokens[i]);
      continue;
    }
    if (!macro.names) {
      out.push(...expand(macro.body, macros, [...busy, tokens[i]]));
      continue;
    }
    if (tokens[i + 1] !== "(") {
      out.push(tokens[i]);
      continue;
    }
    const name = tokens[i], given = [[]];
    let depth = 0;
    for (i++; i < tokens.length; i++) {
      const token = tokens[i];
      if (token === "(" && depth++ === 0) continue;
      if (token === ")" && --depth === 0) break;
      if (token === "," && depth === 1) given.push([]);
      else given.at(-1).push(token);
    }
    const body = macro.body.flatMap((token) => {
      const place = macro.names.indexOf(token);
      return place < 0 ? [token] : expand(given[place] ?? [], macros, busy);
    });
    out.push(...expand(body, macros, [...busy, name]));
  }
  return out;
}

function preprocess(text, macros) {
  const out = [], on = [];
  const live = () => on.every((state) => state === "yes");
  const test = (line) => {
    const tokens = words(line.replace(/\bdefined\s*(?:\(\s*(\w+)\s*\)|(\w+))/g, (_, a, b) => (macros.has(a ?? b) ? "1" : "0")));
    return calculate(expand(tokens, macros), () => 0) !== 0;
  };
  for (const line of text.replace(/\\\r?\n/g, "").split(/\r?\n/)) {
    const found = /^\s*#\s*(\w*)\s*(.*)$/.exec(line);
    if (!found) {
      if (live()) out.push(...words(line));
      continue;
    }
    const [, order, rest] = found;
    switch (order) {
      case "if": on.push(!live() ? "over" : test(rest) ? "yes" : "no"); break;
      case "ifdef": on.push(!live() ? "over" : macros.has(rest.trim()) ? "yes" : "no"); break;
      case "ifndef": on.push(!live() ? "over" : macros.has(rest.trim()) ? "no" : "yes"); break;
      case "elif": case "else": {
        if (on.length === 0) throw new Refusal(`'${order}' : unexpected directive found without a matching #if`);
        const state = on.pop();
        if (state !== "no") on.push("over");
        else on.push(!live() ? "over" : order === "else" || test(rest) ? "yes" : "no");
        break;
      }
      case "endif":
        if (on.length === 0) throw new Refusal("'endif' : unexpected #endif found without a matching #if");
        on.pop();
        break;
      case "define": {
        const parts = live() && /^(\w+)(\(([^)]*)\))?\s*(.*)$/.exec(rest);
        if (parts) macros.set(parts[1], { names: parts[2] ? parts[3].split(",").map((name) => name.trim()) : null, body: words(parts[4]) });
        break;
      }
      case "undef": if (live()) macros.delete(rest.trim()); break;
      case "error": if (live()) throw new Refusal(`'error' : ${rest}`); break;
    }
  }
  if (on.length > 0) throw new Refusal("'' : unexpected end of file found in conditional block");
  return expand(out, macros);
}

// ---- what is declared -------------------------------------------------------------------------------------------------

const QUALIFIERS = new Set(["const", "uniform", "attribute", "varying", "in", "out", "inout", "centroid", "flat", "smooth", "invariant",
  "highp", "mediump", "lowp", "noperspective", "sample", "precise"]);
const CLOSING = { "(": ")", "[": "]", "{": "}" };

// The place after the bracket that closes the one at `at`.
function after(tokens, at) {
  const open = [];
  for (let i = at; i < tokens.length; i++) {
    if (CLOSING[tokens[i]]) open.push(CLOSING[tokens[i]]);
    else if (tokens[i] === open.at(-1) && open.pop() && open.length === 0) return i + 1;
  }
  throw new Refusal("'' : syntax error");
}

class Shader {
  uniforms = [];
  blocks = [];
  inputs = [];
  outputs = [];
  structs = new Map();
  constants = new Map();
  functions = new Map();
  // Names read by what is outside of functions.
  loose = [];

  constructor(isVertex, modern) {
    this.isVertex = isVertex;
    this.modern = modern;
  }

  read(tokens) {
    let at = 0;
    while (at < tokens.length) {
      if (tokens[at] === ";") {
        at++;
        continue;
      }
      let end = at;
      while (end < tokens.length && tokens[end] !== ";" && tokens[end] !== "{") end = CLOSING[tokens[end]] ? after(tokens, end) : end + 1;
      if (end >= tokens.length) throw new Refusal("'' : syntax error");
      const head = tokens.slice(at, end);
      if (tokens[end] === ";") {
        this.declare(head);
        at = end + 1;
        continue;
      }
      const close = after(tokens, end), body = tokens.slice(end + 1, close - 1);
      const q = this.qualifiers(head);
      if (head[q.at] === "struct") {
        this.structs.set(head[q.at + 1], this.fields(body));
        let tail = close;
        while (tokens[tail] !== ";" && tail < tokens.length) tail++;
        if (tail > close) this.declare([...head.slice(0, q.at), head[q.at + 1], ...tokens.slice(close, tail)]);
        at = tail + 1;
      } else if (q.set.has("uniform") || (q.set.has("out") && head.length === q.at + 1)) {
        let tail = close;
        while (tokens[tail] !== ";" && tail < tokens.length) tail++;
        const [instance, ...sizes] = tokens.slice(close, tail);
        this.blocks.push({ name: head[q.at], instance: instance ?? "", count: sizes.length ? this.size(sizes.slice(1, -1)) : 0, fields: this.fields(body), binding: q.binding });
        at = tail + 1;
      } else if (tokens[end - 1] === ")") {
        const name = head[head.indexOf("(") - 1];
        this.functions.set(name, [...(this.functions.get(name) ?? []), ...head, ...body]);
        at = close;
      } else {
        // The braces of a list of values.
        let tail = close;
        while (tokens[tail] !== ";" && tail < tokens.length) tail++;
        this.declare(tokens.slice(at, tail));
        at = tail + 1;
      }
    }
  }

  qualifiers(tokens) {
    const set = new Set();
    let at = 0, location = -1, binding = 0;
    for (; at < tokens.length; at++) {
      if (tokens[at] === "layout") {
        const end = after(tokens, at + 1), inside = tokens.slice(at + 2, end - 1);
        const place = inside.indexOf("location"), base = inside.indexOf("binding");
        if (place >= 0) location = parseInt(inside[place + 2]);
        if (base >= 0) binding = parseInt(inside[base + 2]);
        at = end - 1;
      } else if (QUALIFIERS.has(tokens[at])) set.add(tokens[at]);
      else break;
    }
    return { set, at, location, binding };
  }

  size(tokens) {
    return calculate(tokens, (name) => this.constants.get(name) ?? 0);
  }

  // `type name[2], other`: a list of {name, type, sizes}.
  declarators(tokens) {
    const type = tokens[0], out = [];
    let at = 1;
    const sizes = () => {
      const found = [];
      while (tokens[at] === "[") {
        const end = after(tokens, at);
        found.push(this.size(tokens.slice(at + 1, end - 1)));
        at = end;
      }
      return found;
    };
    const common = sizes();
    while (at < tokens.length) {
      const name = tokens[at++], own = sizes();
      let value = null;
      if (tokens[at] === "=") {
        const start = ++at;
        while (at < tokens.length && tokens[at] !== ",") at = CLOSING[tokens[at]] ? after(tokens, at) : at + 1;
        value = tokens.slice(start, at);
      }
      out.push({ name, type, sizes: [...own, ...common], value });
      if (at < tokens.length && tokens[at++] !== ",") throw new Refusal(`'${tokens[at - 1]}' : syntax error`);
    }
    return out;
  }

  fields(tokens) {
    const out = [];
    let start = 0;
    for (let i = 0; i < tokens.length; i++) {
      if (tokens[i] !== ";") continue;
      const line = tokens.slice(start, i);
      out.push(...this.declarators(line.slice(this.qualifiers(line).at)));
      start = i + 1;
    }
    return out;
  }

  declare(tokens) {
    if (tokens[0] === "precision") return;
    const q = this.qualifiers(tokens), rest = tokens.slice(q.at);
    // `invariant gl_Position` and the prototype of a function say nothing new.
    if (rest.length < 2 || rest[2] === "(") return;
    if (!types[rest[0]] && !this.structs.has(rest[0])) throw new Refusal(`'${rest[0]}' : syntax error`);
    for (const variable of this.declarators(rest)) {
      variable.location = q.location;
      if (q.set.has("uniform")) this.uniforms.push(variable);
      else if (q.set.has("attribute") || q.set.has("in")) this.inputs.push(variable);
      else if (q.set.has("out")) this.outputs.push(variable);
      else if (q.set.has("varying")) (this.isVertex ? this.outputs : this.inputs).push(variable);
      else if (variable.value) {
        this.loose.push(...variable.value);
        if (q.set.has("const") && (rest[0] === "int" || rest[0] === "uint")) this.constants.set(variable.name, this.size(variable.value));
      }
    }
  }

  // The names that `main` reaches.
  used() {
    const seen = new Set(this.loose), next = ["main"], done = new Set();
    for (const name of this.loose) if (this.functions.has(name)) next.push(name);
    while (next.length > 0) {
      const name = next.pop();
      if (done.has(name)) continue;
      done.add(name);
      for (const token of this.functions.get(name)) {
        if (!isName(token)) continue;
        seen.add(token);
        if (this.functions.has(token) && !done.has(token)) next.push(token);
      }
    }
    return seen;
  }
}

// A shader's declarations, or why it is none.
function compile(text, isVertex, version, extensions) {
  const plain = text.replace(/\/\*[^]*?\*\//g, (comment) => comment.replace(/[^\n]/g, "") || " ").replace(/\/\/[^\n]*/g, "");
  const modern = /^\s*#version\s+300\s+es\b/.test(text);
  try {
    if (/^\s*#version\s+(?!100\b|300\s+es\b)/.test(plain) || (modern && version < 2)) throw new Refusal("'300' : client/version number not supported");
    const macros = new Map([["GL_ES", { body: ["1"] }], ["__VERSION__", { body: [modern ? "300" : "100"] }], ["GL_FRAGMENT_PRECISION_HIGH", { body: ["1"] }]]);
    for (const name of extensions) macros.set(`GL_${name}`, { body: ["1"] });
    const shader = new Shader(isVertex, modern);
    shader.read(preprocess(plain, macros));
    if (!shader.functions.has("main")) throw new Refusal("'' : Missing main()");
    return { shader, log: "" };
  } catch (error) {
    if (!(error instanceof Refusal)) throw error;
    return { shader: null, log: `ERROR: 0:1: ${error.message}\n\0` };
  }
}

// ---- programs ---------------------------------------------------------------------------------------------------------

// A variable as `getActiveUniform` counts it: structs by their members, arrays of numbers as one.
function flatten(shader, variable, prefix, out) {
  const name = prefix + variable.name;
  const [first, ...others] = variable.sizes;
  const fields = shader.structs.get(variable.type);
  if (first !== undefined && (fields || others.length > 0)) {
    for (let i = 0; i < first; i++) flatten(shader, { ...variable, name: `${name}[${i}]`, sizes: others }, "", out);
  } else if (fields) {
    for (const field of fields) flatten(shader, field, `${name}.`, out);
  } else {
    out.push({ name: first === undefined ? name : `${name}[0]`, type: types[variable.type], size: first ?? 1, isArray: first !== undefined });
  }
  return out;
}

// Where the members of a block stand in its buffer, by the rules of `std140`.
function place(uniforms) {
  let at = 0;
  for (const u of uniforms) {
    const { columns, rows } = u.type, isMatrix = columns > 1;
    const align = u.isArray || isMatrix ? 16 : rows === 1 ? 4 : rows === 2 ? 8 : 16;
    at = Math.ceil(at / align) * align;
    u.offset = at;
    u.matrixStride = isMatrix ? 16 : 0;
    const one = isMatrix ? 16 * columns : 4 * rows;
    u.arrayStride = u.isArray ? Math.ceil(one / 16) * 16 : 0;
    at += u.isArray ? u.arrayStride * u.size : one;
  }
  return at;
}

// `bound`: the places that `bindAttribLocation` gave.
function link(vertex, fragment, bound) {
  const fail = (log) => ({ ok: false, log: `${log}\n\0` });
  if (vertex.modern !== fragment.modern) return fail("Versions of linked shaders have to match.");
  const uniforms = new Map(), blocks = [];
  const read = fragment.used();
  for (const input of fragment.inputs) {
    if (read.has(input.name) && !vertex.outputs.some((output) => output.name === input.name && output.type === input.type)) {
      return fail(`FRAGMENT varying ${input.name} does not match any VERTEX varying`);
    }
  }
  for (const shader of [vertex, fragment]) {
    const used = shader === fragment ? read : shader.used();
    for (const variable of shader.uniforms) {
      if (used.has(variable.name)) for (const u of flatten(shader, variable, "", [])) if (!uniforms.has(u.name)) uniforms.set(u.name, { ...u, block: -1 });
    }
    for (const block of shader.blocks) {
      if (blocks.some((other) => other.name === block.name || other.name === `${block.name}[0]`)) continue;
      const members = block.fields.flatMap((field) => flatten(shader, field, block.instance ? `${block.name}.` : "", []));
      const size = place(members);
      for (const u of members) uniforms.set(u.name, { ...u, block: blocks.length });
      for (let i = 0; i < (block.count || 1); i++) {
        blocks.push({ name: block.count ? `${block.name}[${i}]` : block.name, size, binding: block.binding, members: members.map((u) => u.name), by: [shader === vertex, shader === fragment] });
      }
    }
  }
  const attributes = [], taken = new Set(), used = vertex.used();
  for (const input of vertex.inputs) {
    if (!used.has(input.name)) continue;
    const type = types[input.type], location = input.location >= 0 ? input.location : (bound.get(input.name) ?? -1);
    attributes.push({ name: input.name, type, size: 1, location });
    if (location >= 0) for (let i = 0; i < type.columns; i++) taken.add(location + i);
  }
  for (const a of attributes) {
    if (a.location >= 0) continue;
    let at = 0;
    while (Array.from({ length: a.type.columns }, (_, i) => at + i).some((i) => taken.has(i))) at++;
    a.location = at;
    for (let i = 0; i < a.type.columns; i++) taken.add(at + i);
  }
  return { ok: true, log: "", uniforms: [...uniforms.values()], attributes, blocks };
}

return { compile, link, types };
