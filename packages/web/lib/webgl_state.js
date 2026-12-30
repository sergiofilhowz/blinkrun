// What a context of WebGL keeps: its objects, its bindings, and what `getParameter` answers.
const tables = library("webgl_tables.js");

const C = Object.fromEntries([...tables.names(tables.constants), ...tables.names(tables.constants2)]);
const copy = (value) => {
  if (value === null || typeof value !== "object") return value;
  if (Array.isArray(value) || ArrayBuffer.isView(value)) return value.slice();
  const [[kind, items]] = Object.entries(value);
  return kind === "Float32Array" ? new Float32Array(items) : kind === "Int32Array" ? new Int32Array(items) : new Uint32Array(items);
};

const DEFAULTS = {
  alpha: true, antialias: true, depth: true, desynchronized: false, failIfMajorPerformanceCaveat: false, powerPreference: "default",
  premultipliedAlpha: true, preserveDrawingBuffer: false, stencil: false, xrCompatible: false,
};

// The arrays of vertices that a draw reads.
const vertexArray = () => ({
  elements: null,
  attributes: Array.from({ length: 16 }, () => ({ enabled: false, size: 4, type: C.FLOAT, normalized: false, stride: 0, offset: 0, buffer: null, divisor: 0, integer: false })),
});

class State {
  errors = [];
  lost = false;
  extensions = new Map();
  formats = [];

  constructor(gl, canvas, sides, version, given) {
    this.gl = gl;
    this.canvas = canvas;
    this.sides = sides;
    this.version = version;
    this.attributes = { ...DEFAULTS };
    for (const name in DEFAULTS) {
      const value = given?.[name];
      if (value !== undefined) this.attributes[name] = typeof DEFAULTS[name] === "boolean" ? !!value : `${value}`;
    }
    this.start();
  }

  // As a new context, and one that came back, begins.
  start() {
    const first = this.version === 1;
    const params = first ? tables.parameters : { ...tables.parameters, ...tables.parameters2 };
    this.params = new Map(Object.entries(params).map(([key, value]) => [+key, copy(value)]));
    const changes = first ? tables.attributes : tables.attributes2;
    for (const [name, otherwise] of [["alpha", false], ["depth", false], ["stencil", true], ["antialias", false]]) {
      if (this.attributes[name] === otherwise) for (const [key, value] of Object.entries(changes[name])) this.params.set(+key, copy(value));
    }
    const { width, height } = this.sides();
    this.params.set(C.VIEWPORT, new Int32Array([0, 0, width, height]));
    this.params.set(C.SCISSOR_BOX, new Int32Array([0, 0, width, height]));
    // By target: what is bound now, as records of the objects.
    this.buffers = new Map();
    this.ranges = new Map();
    this.queries = new Map();
    this.units = Array.from({ length: 64 }, () => ({ textures: new Map(), sampler: null }));
    this.unit = 0;
    this.generic = Array.from({ length: 16 }, () => new Float32Array([0, 0, 0, 1]));
    this.plain = vertexArray();
    this.vertices = this.plain;
    this.program = null;
    this.drawing = null;
    this.reading = null;
    this.renderbuffer = null;
    this.feedback = null;
    // Of the time before a loss nothing is left: records remember which life they are from.
    this.life = {};
  }

  fail(code) {
    if (!this.errors.includes(code)) this.errors.push(code);
    return undefined;
  }

  bad() { return this.fail(C.INVALID_ENUM); }
  wrong() { return this.fail(C.INVALID_VALUE); }
  refuse() { return this.fail(C.INVALID_OPERATION); }

  has(extension) { return this.extensions.has(extension); }

  get modern() { return this.version === 2; }

  bufferAt(target) {
    if (target === C.ELEMENT_ARRAY_BUFFER) return this.vertices.elements;
    return this.buffers.get(target) ?? null;
  }

  texture(target) {
    const on = target >= C.TEXTURE_CUBE_MAP_POSITIVE_X && target <= C.TEXTURE_CUBE_MAP_NEGATIVE_Z ? C.TEXTURE_CUBE_MAP : target;
    return this.units[this.unit].textures.get(on) ?? null;
  }

  framebuffer(target) { return target === C.READ_FRAMEBUFFER ? this.reading : this.drawing; }

  // Null and an error for what a context doesn't know.
  parameter(name) {
    const live = bindings.get(name);
    if (live && (this.modern || live.first || (name === 34229 && this.has("OES_vertex_array_object")))) return live.read(this);
    const value = this.params.get(name);
    if (value === undefined) {
      this.bad();
      return null;
    }
    return copy(value);
  }
}

const object = (record) => record?.object ?? null;
const bindings = new Map();
const bind = (first, name, read) => bindings.set(C[name], { first, read });
bind(true, "ARRAY_BUFFER_BINDING", (s) => object(s.bufferAt(C.ARRAY_BUFFER)));
bind(true, "ELEMENT_ARRAY_BUFFER_BINDING", (s) => object(s.vertices.elements));
bind(true, "CURRENT_PROGRAM", (s) => object(s.program));
bind(true, "FRAMEBUFFER_BINDING", (s) => object(s.drawing));
bind(false, "READ_FRAMEBUFFER_BINDING", (s) => object(s.reading));
bind(true, "RENDERBUFFER_BINDING", (s) => object(s.renderbuffer));
bind(true, "ACTIVE_TEXTURE", (s) => C.TEXTURE0 + s.unit);
bind(true, "TEXTURE_BINDING_2D", (s) => object(s.texture(C.TEXTURE_2D)));
bind(true, "TEXTURE_BINDING_CUBE_MAP", (s) => object(s.texture(C.TEXTURE_CUBE_MAP)));
bind(false, "TEXTURE_BINDING_3D", (s) => object(s.texture(C.TEXTURE_3D)));
bind(false, "TEXTURE_BINDING_2D_ARRAY", (s) => object(s.texture(C.TEXTURE_2D_ARRAY)));
bind(false, "VERTEX_ARRAY_BINDING", (s) => object(s.vertices));
bind(false, "SAMPLER_BINDING", (s) => object(s.units[s.unit].sampler));
bind(false, "TRANSFORM_FEEDBACK_BINDING", (s) => object(s.feedback));
bind(true, "COMPRESSED_TEXTURE_FORMATS", (s) => new Uint32Array(s.formats));
for (const [name, target] of [["COPY_READ_BUFFER", "COPY_READ_BUFFER"], ["COPY_WRITE_BUFFER", "COPY_WRITE_BUFFER"],
  ["PIXEL_PACK_BUFFER_BINDING", "PIXEL_PACK_BUFFER"], ["PIXEL_UNPACK_BUFFER_BINDING", "PIXEL_UNPACK_BUFFER"],
  ["TRANSFORM_FEEDBACK_BUFFER_BINDING", "TRANSFORM_FEEDBACK_BUFFER"], ["UNIFORM_BUFFER_BINDING", "UNIFORM_BUFFER"]]) {
  bind(false, name, (s) => object(s.bufferAt(C[target])));
}

return { State, C, tables, copy, object, vertexArray };
