// WebGL 1 and 2: contexts that answer what those of Chromium answer, with its software renderer SwiftShader, take shaders and
// draws and tell their errors, but draw nothing except the colours of `clear`. Whoever asks for `getContext("webgl")` or touches
// one of the classes loads this and the files beside it, nobody else.
const { State, C, tables, copy } = library("webgl_state.js");
const { plain, buffers } = library("webgl_actions.js");
const { textures, framebuffers } = library("webgl_textures.js");
const { programs, draws, queries } = library("webgl_programs.js");

const { defineProperty } = Object;
// Only this file makes the objects.
const OURS = Symbol();
const states = new WeakMap();
let recordOf, locationOf;

function illegal(Class) {
  throw new TypeError(`Failed to construct '${Class.name}': Illegal constructor`);
}

class WebGLObject {
  #record;
  constructor(ours, record) {
    if (ours !== OURS) illegal(new.target);
    this.#record = record;
  }
  static {
    recordOf = (value) => (typeof value === "object" && value !== null && #record in value ? value.#record : undefined);
  }
}
class WebGLBuffer extends WebGLObject {}
class WebGLFramebuffer extends WebGLObject {}
class WebGLProgram extends WebGLObject {}
class WebGLQuery extends WebGLObject {}
class WebGLRenderbuffer extends WebGLObject {}
class WebGLSampler extends WebGLObject {}
class WebGLShader extends WebGLObject {}
class WebGLSync extends WebGLObject {}
class WebGLTexture extends WebGLObject {}
class WebGLTransformFeedback extends WebGLObject {}
class WebGLVertexArrayObject extends WebGLObject {}
const Classes = {
  Buffer: WebGLBuffer, Framebuffer: WebGLFramebuffer, Program: WebGLProgram, Query: WebGLQuery, Renderbuffer: WebGLRenderbuffer, Sampler: WebGLSampler,
  Shader: WebGLShader, Sync: WebGLSync, Texture: WebGLTexture, TransformFeedback: WebGLTransformFeedback, VertexArrayObject: WebGLVertexArrayObject,
};

class WebGLUniformLocation {
  #at;
  constructor(ours, at) {
    if (ours !== OURS) illegal(new.target);
    this.#at = at;
  }
  static {
    locationOf = (value) => (typeof value === "object" && value !== null && #at in value ? value.#at : undefined);
  }
}

class WebGLActiveInfo {
  #info;
  constructor(ours, info) {
    if (ours !== OURS) illegal(new.target);
    this.#info = info;
  }
  get size() { return this.#info.size; }
  get type() { return this.#info.type; }
  get name() { return this.#info.name; }
}

class WebGLShaderPrecisionFormat {
  #info;
  constructor(ours, info) {
    if (ours !== OURS) illegal(new.target);
    this.#info = info;
  }
  get rangeMin() { return this.#info[0]; }
  get rangeMax() { return this.#info[1]; }
  get precision() { return this.#info[2]; }
}

class WebGLContextEvent extends Event {
  #message;
  constructor(type, init) {
    if (arguments.length < 1) throw new TypeError("Failed to construct 'WebGLContextEvent': 1 argument required, but only 0 present.");
    super(type, init);
    this.#message = init?.statusMessage === undefined ? "" : `${init.statusMessage}`;
  }
  get statusMessage() { return this.#message; }
}

class WebGLRenderingContext {
  constructor() { illegal(new.target); }
}
class WebGL2RenderingContext {
  constructor() { illegal(new.target); }
}

// ---- objects ----------------------------------------------------------------------------------------------------------

const extras = {
  Buffer: () => ({ bytes: new Uint8Array(0), usage: C.STATIC_DRAW }),
  Framebuffer: () => ({ points: new Map() }),
  Program: () => ({ shaders: [], bound: new Map(), log: "", made: null, link: null, isValid: false, isGoing: false, varyings: [], varyingMode: C.INTERLEAVED_ATTRIBS }),
  Query: () => ({ target: 0, isReady: false }),
  Renderbuffer: () => ({ width: 0, height: 0, format: C.RGBA4, samples: 0 }),
  Sampler: () => ({ settings: new Map() }),
  Texture: () => ({ target: 0, settings: new Map(), levels: new Map(), isFixed: false }),
};

State.prototype.make = function (kind, extra = extras[kind]?.()) {
  const record = { kind, state: this, life: this.life, isDeleted: false, wasBound: false, ...extra };
  record.object = new Classes[kind](OURS, record);
  return record;
};
State.prototype.location = (at) => new WebGLUniformLocation(OURS, at);
State.prototype.info = (info) => new WebGLActiveInfo(OURS, info);

const objects = {
  createShader(s, type) {
    if (type !== C.VERTEX_SHADER && type !== C.FRAGMENT_SHADER) return s.bad(), null;
    return s.make("Shader", { type, source: "", log: "", made: null, isGoing: false }).object;
  },
  createVertexArray: (s) => {
    const { elements, attributes } = library("webgl_state.js").vertexArray();
    return s.make("VertexArrayObject", { elements, attributes }).object;
  },
};
for (const kind of ["Buffer", "Framebuffer", "Program", "Query", "Renderbuffer", "Sampler", "Texture", "TransformFeedback"]) objects[`create${kind}`] = (s) => s.make(kind).object;

// What a deleted object leaves where it was bound.
const forget = {
  Buffer(s, record) {
    for (const [target, bound] of s.buffers) if (bound === record) s.buffers.set(target, null);
    if (s.vertices.elements === record) s.vertices.elements = null;
    for (const a of s.vertices.attributes) if (a.buffer === record) a.buffer = null;
    for (const range of s.ranges.values()) if (range.record === record) range.record = null;
  },
  Framebuffer(s, record) {
    if (s.drawing === record) s.drawing = null;
    if (s.reading === record) s.reading = null;
  },
  Renderbuffer(s, record) {
    if (s.renderbuffer === record) s.renderbuffer = null;
    detach(s, record);
  },
  Texture(s, record) {
    for (const unit of s.units) for (const [target, bound] of unit.textures) if (bound === record) unit.textures.delete(target);
    detach(s, record);
  },
  Sampler(s, record) {
    for (const unit of s.units) if (unit.sampler === record) unit.sampler = null;
  },
  VertexArray(s, record) {
    if (s.vertices === record) s.vertices = s.plain;
  },
};
const detach = (s, record) => {
  for (const frame of [s.drawing, s.reading]) if (frame) for (const [point, attachment] of frame.points) if (attachment.record === record) frame.points.delete(point);
};
for (const [kind, isOf] of [["Buffer"], ["Framebuffer"], ["Program"], ["Query"], ["Renderbuffer"], ["Sampler"], ["Shader"], ["Sync"], ["Texture"], ["TransformFeedback"], ["VertexArray"]].map(([kind]) => [kind, kind === "Program" || kind === "Shader" || kind === "Sync" || kind === "Sampler"])) {
  objects[`is${kind}`] = (s, record) => record !== null && !record.isDeleted && (isOf || record.wasBound);
  objects[`delete${kind}`] = (s, record) => {
    if (!record || record.isDeleted) return;
    // Those in use go when nobody uses them any more.
    if (kind === "Program" || kind === "Shader") {
      record.isGoing = true;
      if (kind === "Program" ? s.program === record : false) return;
    }
    record.isDeleted = true;
    forget[kind]?.(s, record);
  };
}

// ---- what a context says of itself ------------------------------------------------------------------------------------

const about = {
  getParameter: (s, name) => s.parameter(name),
  getError: (s) => s.errors.shift() ?? 0,
  isContextLost: (s) => s.lost,
  getContextAttributes: (s) => ({ ...s.attributes }),
  getSupportedExtensions: (s) => [...known.values()].filter((e) => e.versions & s.version).map((e) => e.name),
  getExtension(s, name) {
    const e = known.get(name.toLowerCase());
    if (!e || !(e.versions & s.version)) return null;
    let object = s.extensions.get(e.name);
    if (!object) {
      object = Object.create(likeOf(e));
      states.set(object, s);
      s.extensions.set(e.name, object);
      for (const [, value] of e.constants) {
        const answer = tables.extensionParameters[value];
        if (answer !== undefined && !s.params.has(value)) s.params.set(value, copy(answer));
      }
      if (e.name.startsWith("WEBGL_compressed") || e.name.startsWith("EXT_texture_compression")) s.formats.push(...e.constants.map(([, value]) => value));
    }
    return object;
  },
  getShaderPrecisionFormat(s, shader, kind) {
    const found = tables.precision[kind];
    if ((shader !== C.VERTEX_SHADER && shader !== C.FRAGMENT_SHADER) || !found) return s.bad(), null;
    return new WebGLShaderPrecisionFormat(OURS, found);
  },
  makeXRCompatible: async () => {},
};

const actions = { ...plain, ...buffers, ...textures, ...framebuffers, ...programs, ...draws, ...queries, ...objects, ...about };

// ---- extensions -------------------------------------------------------------------------------------------------------

const known = new Map();
for (const line of tables.extensions.trim().split("\n")) {
  const [name, versions, tag, ...rest] = line.split(" ");
  const constants = rest.filter((word) => word.includes("=")).map((word) => word.split("=")).map(([name, value]) => [name, +value]);
  known.set(name.toLowerCase(), { name, versions: +versions, tag, constants, methods: rest.filter((word) => word.endsWith("()")).map((word) => word.slice(0, -2)), like: null });
}

const extensionActions = {
  loseContext: (s) => lose(s),
  restoreContext: (s) => restore(s),
  getTranslatedShaderSource: (s, shader) => recordOf(shader)?.source ?? "",
  getSupportedProfiles: () => ["ldr"],
  polygonModeWEBGL: (s, face, mode) => void s.params.set(2880, mode),
  polygonOffsetClampEXT: (s, factor, units, clamp) => void (plain.polygonOffset(s, factor, units), s.params.set(36379, clamp)),
  clipControlEXT: (s, origin, depth) => void s.params.set(37724, origin).set(37725, depth),
  drawBuffersWEBGL: (s, list) => framebuffers.drawBuffers(s, list),
};
// Those that WebGL 2 has without an extension, under their plain names.
const renamed = {
  createVertexArrayOES: "createVertexArray", deleteVertexArrayOES: "deleteVertexArray", isVertexArrayOES: "isVertexArray", bindVertexArrayOES: "bindVertexArray",
  drawArraysInstancedANGLE: "drawArraysInstanced", drawElementsInstancedANGLE: "drawElementsInstanced", vertexAttribDivisorANGLE: "vertexAttribDivisor",
};

function likeOf(e) {
  if (e.like) return e.like;
  e.like = {};
  for (const [name, value] of e.constants) defineProperty(e.like, name, { value, enumerable: true });
  for (const name of e.methods) {
    const run = renamed[name] ? wrap("", renamed[name], signatures.get(renamed[name])) : function (...args) {
      const s = states.get(this);
      return s && (!s.lost || name === "restoreContext" || name === "loseContext") ? extensionActions[name]?.(s, ...args) : undefined;
    };
    defineProperty(run, "name", { value: name });
    defineProperty(e.like, name, { value: run, enumerable: true, writable: true, configurable: true });
  }
  defineProperty(e.like, Symbol.toStringTag, { value: e.tag, configurable: true });
  return e.like;
}

// ---- losing the context and having it back ----------------------------------------------------------------------------

function lose(s) {
  if (s.lost) return void s.refuse();
  s.lost = true;
  s.errors = [C.CONTEXT_LOST_WEBGL];
  s.mayReturn = false;
  internals.later(() => {
    const event = new WebGLContextEvent("webglcontextlost", { cancelable: true });
    internals.dispatch(s.canvas, event);
    s.mayReturn = event.defaultPrevented;
  });
}

function restore(s) {
  if (!s.lost || !s.mayReturn) return void s.refuse();
  internals.later(() => {
    if (!s.lost) return;
    s.lost = false;
    s.errors = [];
    s.start();
    internals.dispatch(s.canvas, new WebGLContextEvent("webglcontextrestored", { cancelable: true }));
  });
}

// ---- the methods of the classes ---------------------------------------------------------------------------------------

const lengthOf = (value) => Math.trunc(+value) || 0;
const plainKinds = { u: (v) => v >>> 0, i: (v) => v | 0, f: (v) => +v, b: (v) => !!v, l: lengthOf, s: (v) => `${v}`, "*": (v) => v };

// Of the methods, those that answer without a context too, and otherwise than with null or nothing.
const lostAnswers = { checkFramebufferStatus: 36061, getAttribLocation: -1, getFragDataLocation: -1, getVertexAttribOffset: 0, getUniformBlockIndex: 0xffffffff, clientWaitSync: 37149 };
const withoutContext = new Set(["getError", "isContextLost", ...Object.keys(objects).filter((name) => name.startsWith("create") && name !== "createShader")]);

function wrap(className, name, codes) {
  const run = actions[name], least = codes.filter((code) => code[0] !== "~").length;
  const readers = codes.map((code) => plainKinds[code.replace("~", "")] ?? null);
  const kinds = codes.map((code) => code.replace(/[~?]/g, "")), nullable = codes.map((code) => code.endsWith("?"));
  const lost = lostAnswers[name] ?? (name.startsWith("is") ? false : name.startsWith("get") || name === "createShader" ? null : undefined);
  const isPeaceful = /^(is|delete|get(Shader|Program)Parameter|attachShader|detachShader|getAttachedShaders)/.test(name);
  const prefix = () => `Failed to execute '${name}' on '${className}': `;
  const f = {
    [name](...args) {
      const s = states.get(this);
      if (!s) throw new TypeError("Illegal invocation");
      if (args.length < least) throw new TypeError(`${prefix()}${least} argument${least === 1 ? "" : "s"} required, but only ${args.length} present.`);
      let isForeign = false;
      for (let i = 0; i < readers.length && i < args.length; i++) {
        const value = args[i];
        if (readers[i]) {
          if (value !== undefined || codes[i][0] !== "~") args[i] = readers[i](value);
          continue;
        }
        if (value === null || value === undefined) {
          if (!nullable[i]) throw new TypeError(`${prefix()}parameter ${i + 1} is not of type 'WebGL${kinds[i]}'.`);
          args[i] = null;
          continue;
        }
        const isPlace = kinds[i] === "UniformLocation";
        const record = isPlace ? locationOf(value) : recordOf(value);
        if (!record || (!isPlace && record.kind !== kinds[i])) throw new TypeError(`${prefix()}parameter ${i + 1} is not of type 'WebGL${kinds[i]}'.`);
        args[i] = record;
        const owner = isPlace ? record.program : record;
        if (owner.state !== s || owner.life !== s.life) isForeign = true;
        else if (record.isDeleted && !isPeaceful) return s.refuse(), lost;
      }
      if (s.lost && !withoutContext.has(name)) return lost;
      if (isForeign) return name.startsWith("is") ? false : (s.refuse(), lost);
      return run?.(s, ...args);
    },
  }[name];
  if (f.length !== least) defineProperty(f, "length", { value: least, configurable: true });
  return f;
}

const signatures = new Map();

function dress(Class, constants, methods) {
  const like = Class.prototype;
  for (const [name, value] of constants) {
    defineProperty(Class, name, { value, enumerable: true });
    defineProperty(like, name, { value, enumerable: true });
  }
  const accessors = {
    canvas: [(s) => s.canvas], drawingBufferWidth: [(s) => s.sides().width], drawingBufferHeight: [(s) => s.sides().height],
    drawingBufferColorSpace: [(s) => s.space ?? "srgb", (s, value) => { if (value === "srgb" || value === "display-p3") s.space = value; }],
    unpackColorSpace: [(s) => s.unpackSpace ?? "srgb", (s, value) => { if (value === "srgb" || value === "display-p3") s.unpackSpace = value; }],
    drawingBufferFormat: [(s) => (s.lost ? 0 : s.attributes.alpha ? C.RGBA8 : C.RGB8)],
  };
  for (const [name, [get, set]] of Object.entries(accessors)) {
    const reads = { get [name]() { const s = states.get(this); if (!s) throw new TypeError("Illegal invocation"); return get(s); } };
    const writes = set && { set [name](value) { const s = states.get(this); if (!s) throw new TypeError("Illegal invocation"); set(s, `${value}`); } };
    defineProperty(like, name, {
      get: Object.getOwnPropertyDescriptor(reads, name).get, set: writes && Object.getOwnPropertyDescriptor(writes, name).set, enumerable: true, configurable: true,
    });
  }
  for (const word of methods.trim().split(/\s+/)) {
    const [name, ...codes] = word.split(",");
    if (Class === WebGL2RenderingContext) signatures.set(name, codes);
    defineProperty(like, name, { value: wrap(Class.name, name, codes), writable: true, enumerable: true, configurable: true });
  }
}

const constants = tables.names(tables.constants);
dress(WebGLRenderingContext, constants, tables.methods);
dress(WebGL2RenderingContext, new Map([...constants, ...tables.names(tables.constants2)]), tables.methods2);

const all = {
  WebGLObject, ...Object.fromEntries(Object.values(Classes).map((Class) => [Class.name, Class])), WebGLUniformLocation, WebGLActiveInfo, WebGLShaderPrecisionFormat,
  WebGLContextEvent, WebGLRenderingContext, WebGL2RenderingContext,
};
for (const [name, Class] of Object.entries(all)) {
  for (const key of ["size", "type", "name", "rangeMin", "rangeMax", "precision", "statusMessage"]) {
    const member = Object.getOwnPropertyDescriptor(Class.prototype, key);
    if (member) defineProperty(Class.prototype, key, { ...member, enumerable: true });
  }
  defineProperty(Class.prototype, Symbol.toStringTag, { value: name, configurable: true });
}

// The context of a canvas, for `getContext`.
function open(canvas, version, attributes) {
  const gl = Object.create((version === 1 ? WebGLRenderingContext : WebGL2RenderingContext).prototype);
  const s = new State(gl, canvas, () => internals.canvasSize(canvas), version, attributes);
  states.set(gl, s);
  return gl;
}

return { ...all, open };
