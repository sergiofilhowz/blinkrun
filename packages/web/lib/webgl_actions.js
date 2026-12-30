// The methods of a context of WebGL that keep something or refuse something: the state, buffers, textures, framebuffers. Each
// has the context's `State` first, and records instead of the objects of the page.
const { C, object, vertexArray } = library("webgl_state.js");

const among = (...names) => new Set(names.map((name) => C[name]));
const bytesOf = (data) => (ArrayBuffer.isView(data) ? new Uint8Array(data.buffer, data.byteOffset, data.byteLength) : new Uint8Array(data));
const isData = (data) => ArrayBuffer.isView(data) || data instanceof ArrayBuffer;
const noOverload = (method, s) => new TypeError(`Failed to execute '${method}' on '${s.modern ? "WebGL2RenderingContext" : "WebGLRenderingContext"}': Overload resolution failed.`);

// ---- plain state ------------------------------------------------------------------------------------------------------

const CAPABILITIES = ["BLEND", "CULL_FACE", "DEPTH_TEST", "DITHER", "POLYGON_OFFSET_FILL", "SAMPLE_ALPHA_TO_COVERAGE", "SAMPLE_COVERAGE", "SCISSOR_TEST", "STENCIL_TEST"];
const capabilities = among(...CAPABILITIES);
const canEnable = (s, cap) => capabilities.has(cap) || (s.modern && cap === C.RASTERIZER_DISCARD) || (cap === 34383 && s.has("EXT_depth_clamp"))
  || (cap === 10754 && s.has("WEBGL_polygon_mode")) || (cap >= 12288 && cap < 12296 && s.has("WEBGL_clip_cull_distance"));
const comparisons = among("NEVER", "LESS", "EQUAL", "LEQUAL", "GREATER", "NOTEQUAL", "GEQUAL", "ALWAYS");
const factors = among("ZERO", "ONE", "SRC_COLOR", "ONE_MINUS_SRC_COLOR", "DST_COLOR", "ONE_MINUS_DST_COLOR", "SRC_ALPHA", "ONE_MINUS_SRC_ALPHA",
  "DST_ALPHA", "ONE_MINUS_DST_ALPHA", "CONSTANT_COLOR", "ONE_MINUS_CONSTANT_COLOR", "CONSTANT_ALPHA", "ONE_MINUS_CONSTANT_ALPHA", "SRC_ALPHA_SATURATE");
const equations = among("FUNC_ADD", "FUNC_SUBTRACT", "FUNC_REVERSE_SUBTRACT");
const isEquation = (s, mode) => equations.has(mode) || ((mode === C.MIN || mode === C.MAX) && (s.modern || s.has("EXT_blend_minmax")));
const stencilActions = among("KEEP", "ZERO", "REPLACE", "INCR", "INCR_WRAP", "DECR", "DECR_WRAP", "INVERT");
const faces = among("FRONT", "BACK", "FRONT_AND_BACK");
const clamp = (n) => Math.min(1, Math.max(0, n)) || 0;
const put = (s, name, value) => { s.params.set(C[name], value); };

const stencil = (face, front, back, values) => (s) => {
  if (face !== C.BACK) front.forEach((name, i) => put(s, name, values[i]));
  if (face !== C.FRONT) back.forEach((name, i) => put(s, name, values[i]));
};

const pixels = {
  [C.UNPACK_ALIGNMENT]: "1248", [C.PACK_ALIGNMENT]: "1248", [C.UNPACK_FLIP_Y_WEBGL]: "flag", [C.UNPACK_PREMULTIPLY_ALPHA_WEBGL]: "flag",
  [C.UNPACK_COLORSPACE_CONVERSION_WEBGL]: "any",
  [C.UNPACK_ROW_LENGTH]: "modern", [C.UNPACK_IMAGE_HEIGHT]: "modern", [C.UNPACK_SKIP_PIXELS]: "modern", [C.UNPACK_SKIP_ROWS]: "modern",
  [C.UNPACK_SKIP_IMAGES]: "modern", [C.PACK_ROW_LENGTH]: "modern", [C.PACK_SKIP_PIXELS]: "modern", [C.PACK_SKIP_ROWS]: "modern",
};

const plain = {
  enable: (s, cap) => (canEnable(s, cap) ? void s.params.set(cap, true) : s.bad()),
  disable: (s, cap) => (canEnable(s, cap) ? void s.params.set(cap, false) : s.bad()),
  isEnabled: (s, cap) => (canEnable(s, cap) ? s.params.get(cap) === true : (s.bad(), false)),
  blendColor: (s, r, g, b, a) => put(s, "BLEND_COLOR", new Float32Array([r, g, b, a])),
  blendEquation: (s, mode) => plain.blendEquationSeparate(s, mode, mode),
  blendEquationSeparate(s, rgb, alpha) {
    if (!isEquation(s, rgb) || !isEquation(s, alpha)) return s.bad();
    put(s, "BLEND_EQUATION_RGB", rgb);
    put(s, "BLEND_EQUATION_ALPHA", alpha);
  },
  blendFunc: (s, source, target) => plain.blendFuncSeparate(s, source, target, source, target),
  blendFuncSeparate(s, sourceColor, targetColor, sourceAlpha, targetAlpha) {
    if (![sourceColor, targetColor, sourceAlpha, targetAlpha].every((factor) => factors.has(factor))) return s.bad();
    const constant = (a, b) => (a === C.CONSTANT_COLOR || a === C.ONE_MINUS_CONSTANT_COLOR) && (b === C.CONSTANT_ALPHA || b === C.ONE_MINUS_CONSTANT_ALPHA);
    if (constant(sourceColor, targetColor) || constant(targetColor, sourceColor)) return s.refuse();
    put(s, "BLEND_SRC_RGB", sourceColor);
    put(s, "BLEND_DST_RGB", targetColor);
    put(s, "BLEND_SRC_ALPHA", sourceAlpha);
    put(s, "BLEND_DST_ALPHA", targetAlpha);
  },
  clearColor: (s, r, g, b, a) => put(s, "COLOR_CLEAR_VALUE", new Float32Array([r, g, b, a])),
  clearDepth: (s, depth) => put(s, "DEPTH_CLEAR_VALUE", clamp(depth)),
  clearStencil: (s, value) => put(s, "STENCIL_CLEAR_VALUE", value),
  colorMask: (s, r, g, b, a) => put(s, "COLOR_WRITEMASK", [r, g, b, a]),
  cullFace: (s, face) => (faces.has(face) ? put(s, "CULL_FACE_MODE", face) : s.bad()),
  frontFace: (s, way) => (way === C.CW || way === C.CCW ? put(s, "FRONT_FACE", way) : s.bad()),
  depthFunc: (s, compare) => (comparisons.has(compare) ? put(s, "DEPTH_FUNC", compare) : s.bad()),
  depthMask: (s, on) => put(s, "DEPTH_WRITEMASK", on),
  depthRange: (s, near, far) => (near > far ? s.refuse() : put(s, "DEPTH_RANGE", new Float32Array([clamp(near), clamp(far)]))),
  hint(s, target, mode) {
    if (![C.FASTEST, C.NICEST, C.DONT_CARE].includes(mode)) return s.bad();
    if (target === C.GENERATE_MIPMAP_HINT || (target === C.FRAGMENT_SHADER_DERIVATIVE_HINT && (s.modern || s.has("OES_standard_derivatives")))) return void s.params.set(target, mode);
    return s.bad();
  },
  lineWidth: (s, width) => (width > 0 ? put(s, "LINE_WIDTH", Math.fround(width)) : s.wrong()),
  pixelStorei(s, name, value) {
    const kind = pixels[name];
    if (!kind || (kind === "modern" && !s.modern)) return s.bad();
    if (kind === "1248" && ![1, 2, 4, 8].includes(value)) return s.wrong();
    if (kind === "modern" && value < 0) return s.wrong();
    s.params.set(name, kind === "flag" ? value !== 0 : value);
  },
  polygonOffset(s, factor, units) {
    put(s, "POLYGON_OFFSET_FACTOR", Math.fround(factor));
    put(s, "POLYGON_OFFSET_UNITS", Math.fround(units));
  },
  sampleCoverage(s, value, invert) {
    put(s, "SAMPLE_COVERAGE_VALUE", Math.fround(clamp(value)));
    put(s, "SAMPLE_COVERAGE_INVERT", invert);
  },
  scissor: (s, x, y, width, height) => (width < 0 || height < 0 ? s.wrong() : put(s, "SCISSOR_BOX", new Int32Array([x, y, width, height]))),
  viewport: (s, x, y, width, height) => (width < 0 || height < 0 ? s.wrong() : put(s, "VIEWPORT", new Int32Array([x, y, Math.min(width, 8192), Math.min(height, 8192)]))),
  stencilFunc: (s, compare, reference, mask) => plain.stencilFuncSeparate(s, C.FRONT_AND_BACK, compare, reference, mask),
  stencilFuncSeparate(s, face, compare, reference, mask) {
    if (!faces.has(face) || !comparisons.has(compare)) return s.bad();
    stencil(face, ["STENCIL_FUNC", "STENCIL_REF", "STENCIL_VALUE_MASK"], ["STENCIL_BACK_FUNC", "STENCIL_BACK_REF", "STENCIL_BACK_VALUE_MASK"], [compare, reference, mask])(s);
  },
  stencilMask: (s, mask) => plain.stencilMaskSeparate(s, C.FRONT_AND_BACK, mask),
  stencilMaskSeparate: (s, face, mask) => (faces.has(face) ? stencil(face, ["STENCIL_WRITEMASK"], ["STENCIL_BACK_WRITEMASK"], [mask])(s) : s.bad()),
  stencilOp: (s, fail, depthFail, pass) => plain.stencilOpSeparate(s, C.FRONT_AND_BACK, fail, depthFail, pass),
  stencilOpSeparate(s, face, fail, depthFail, pass) {
    if (!faces.has(face) || ![fail, depthFail, pass].every((action) => stencilActions.has(action))) return s.bad();
    stencil(face, ["STENCIL_FAIL", "STENCIL_PASS_DEPTH_FAIL", "STENCIL_PASS_DEPTH_PASS"], ["STENCIL_BACK_FAIL", "STENCIL_BACK_PASS_DEPTH_FAIL", "STENCIL_BACK_PASS_DEPTH_PASS"], [fail, depthFail, pass])(s);
  },
};

// ---- buffers and vertices ---------------------------------------------------------------------------------------------

const oldTargets = among("ARRAY_BUFFER", "ELEMENT_ARRAY_BUFFER");
const newTargets = among("COPY_READ_BUFFER", "COPY_WRITE_BUFFER", "PIXEL_PACK_BUFFER", "PIXEL_UNPACK_BUFFER", "TRANSFORM_FEEDBACK_BUFFER", "UNIFORM_BUFFER");
const isTarget = (s, target) => oldTargets.has(target) || (s.modern && newTargets.has(target));
const usages = among("STREAM_DRAW", "STATIC_DRAW", "DYNAMIC_DRAW", "STREAM_READ", "STREAM_COPY", "STATIC_READ", "STATIC_COPY", "DYNAMIC_READ", "DYNAMIC_COPY");
const vertexTypes = { [C.BYTE]: 1, [C.UNSIGNED_BYTE]: 1, [C.SHORT]: 2, [C.UNSIGNED_SHORT]: 2, [C.FLOAT]: 4, [C.INT]: 4, [C.UNSIGNED_INT]: 4, [C.HALF_FLOAT]: 2,
  [C.INT_2_10_10_10_REV]: 4, [C.UNSIGNED_INT_2_10_10_10_REV]: 4 };

// The buffer at a target, or an error for the target or for the want of a buffer.
function wanted(s, target) {
  if (!isTarget(s, target)) return void s.bad();
  return s.bufferAt(target) ?? void s.refuse();
}

function part(data, offset = 0, length = 0) {
  if (!ArrayBuffer.isView(data)) return bytesOf(data);
  const size = data.BYTES_PER_ELEMENT ?? 1, from = offset * size;
  const to = length ? from + length * size : data.byteLength;
  return from > data.byteLength || to > data.byteLength ? null : bytesOf(data).subarray(from, to);
}

const buffers = {
  bindBuffer(s, target, record) {
    if (!isTarget(s, target)) return s.bad();
    if (record) {
      const isIndex = target === C.ELEMENT_ARRAY_BUFFER;
      const isCopy = target === C.COPY_READ_BUFFER || target === C.COPY_WRITE_BUFFER;
      if (!isCopy && record.isIndex !== undefined && record.isIndex !== isIndex) return s.refuse();
      if (!isCopy) record.isIndex ??= isIndex;
      record.wasBound = true;
    }
    if (target === C.ELEMENT_ARRAY_BUFFER) s.vertices.elements = record;
    else s.buffers.set(target, record);
  },
  bindBufferBase(s, target, index, record) {
    if (target !== C.UNIFORM_BUFFER && target !== C.TRANSFORM_FEEDBACK_BUFFER) return s.bad();
    if (index >= (target === C.UNIFORM_BUFFER ? 72 : 4)) return s.wrong();
    buffers.bindBuffer(s, target, record);
    s.ranges.set(`${target},${index}`, { record, offset: 0, size: 0 });
  },
  bindBufferRange(s, target, index, record, offset, size) {
    if (record && (offset < 0 || size <= 0 || (target === C.UNIFORM_BUFFER && offset % 256 !== 0))) return s.wrong();
    buffers.bindBufferBase(s, target, index, record);
    const range = s.ranges.get(`${target},${index}`);
    if (range) Object.assign(range, { offset, size });
  },
  getIndexedParameter(s, name, index) {
    const target = name === C.UNIFORM_BUFFER_BINDING || name === C.UNIFORM_BUFFER_START || name === C.UNIFORM_BUFFER_SIZE ? C.UNIFORM_BUFFER : C.TRANSFORM_FEEDBACK_BUFFER;
    const range = s.ranges.get(`${target},${index}`);
    switch (name) {
      case C.UNIFORM_BUFFER_BINDING: case C.TRANSFORM_FEEDBACK_BUFFER_BINDING: return object(range?.record);
      case C.UNIFORM_BUFFER_START: case C.TRANSFORM_FEEDBACK_BUFFER_START: return range?.offset ?? 0;
      case C.UNIFORM_BUFFER_SIZE: case C.TRANSFORM_FEEDBACK_BUFFER_SIZE: return range?.size ?? 0;
    }
    s.bad();
    return null;
  },
  bufferData(s, target, data, usage, offset, length) {
    const record = wanted(s, target);
    if (!record) return;
    if (!usages.has(usage)) return s.bad();
    if (data === null || data === undefined) return s.wrong();
    let bytes;
    if (isData(data)) bytes = part(data, offset >>> 0, length >>> 0)?.slice();
    else if (+data >= 0) bytes = new Uint8Array(+data);
    if (!bytes) return s.wrong();
    record.bytes = bytes;
    record.usage = usage;
  },
  bufferSubData(s, target, at, data, offset, length) {
    const record = wanted(s, target);
    if (!record || data === null) return;
    if (!isData(data)) throw noOverload("bufferSubData", s);
    const bytes = part(data, offset >>> 0, length >>> 0);
    if (!bytes || at < 0 || at + bytes.length > record.bytes.length) return s.wrong();
    record.bytes.set(bytes, at);
  },
  getBufferSubData(s, target, at, data, offset, length) {
    const record = wanted(s, target);
    if (!record) return;
    const bytes = part(data, offset >>> 0, length >>> 0);
    if (!bytes || at < 0 || at + bytes.length > record.bytes.length) return s.wrong();
    bytes.set(record.bytes.subarray(at, at + bytes.length));
  },
  copyBufferSubData(s, from, to, readAt, writeAt, size) {
    const source = wanted(s, from), target = wanted(s, to);
    if (!source || !target) return;
    if (readAt < 0 || writeAt < 0 || size < 0 || readAt + size > source.bytes.length || writeAt + size > target.bytes.length) return s.wrong();
    target.bytes.set(source.bytes.slice(readAt, readAt + size), writeAt);
  },
  getBufferParameter(s, target, name) {
    const record = wanted(s, target);
    if (!record) return null;
    if (name === C.BUFFER_SIZE) return record.bytes.length;
    if (name === C.BUFFER_USAGE) return record.usage;
    s.bad();
    return null;
  },
  bindVertexArray(s, record) {
    if (record) record.wasBound = true;
    s.vertices = record ?? s.plain;
  },
  enableVertexAttribArray: (s, index) => (index < 16 ? void (s.vertices.attributes[index].enabled = true) : s.wrong()),
  disableVertexAttribArray: (s, index) => (index < 16 ? void (s.vertices.attributes[index].enabled = false) : s.wrong()),
  vertexAttribDivisor: (s, index, divisor) => (index < 16 ? void (s.vertices.attributes[index].divisor = divisor) : s.wrong()),
  vertexAttribPointer: (s, index, size, type, normalized, stride, offset) => pointer(s, index, size, type, normalized, stride, offset, false),
  vertexAttribIPointer: (s, index, size, type, stride, offset) => pointer(s, index, size, type, false, stride, offset, true),
  getVertexAttrib(s, index, name) {
    if (index >= 16) return s.wrong(), null;
    const a = s.vertices.attributes[index];
    switch (name) {
      case C.VERTEX_ATTRIB_ARRAY_BUFFER_BINDING: return object(a.buffer);
      case C.VERTEX_ATTRIB_ARRAY_ENABLED: return a.enabled;
      case C.VERTEX_ATTRIB_ARRAY_SIZE: return a.size;
      case C.VERTEX_ATTRIB_ARRAY_STRIDE: return a.stride;
      case C.VERTEX_ATTRIB_ARRAY_TYPE: return a.type;
      case C.VERTEX_ATTRIB_ARRAY_NORMALIZED: return a.normalized;
      case C.CURRENT_VERTEX_ATTRIB: return s.generic[index].slice();
      case C.VERTEX_ATTRIB_ARRAY_DIVISOR: if (s.modern || s.has("ANGLE_instanced_arrays")) return a.divisor; break;
      case C.VERTEX_ATTRIB_ARRAY_INTEGER: if (s.modern) return a.integer; break;
    }
    s.bad();
    return null;
  },
  getVertexAttribOffset(s, index, name) {
    if (index >= 16) return s.wrong(), 0;
    if (name !== C.VERTEX_ATTRIB_ARRAY_POINTER) return s.bad(), 0;
    return s.vertices.attributes[index].offset;
  },
};

function pointer(s, index, size, type, normalized, stride, offset, integer) {
  if (index >= 16 || size < 1 || size > 4 || stride < 0 || stride > 255 || offset < 0) return s.wrong();
  const width = vertexTypes[type];
  if (!width || (!s.modern && (type === C.INT || type === C.UNSIGNED_INT || type === C.HALF_FLOAT)) || (integer && type === C.FLOAT)) return s.bad();
  if (stride % width !== 0 || offset % width !== 0) return s.refuse();
  const buffer = s.bufferAt(C.ARRAY_BUFFER);
  if (!buffer && offset !== 0) return s.refuse();
  Object.assign(s.vertices.attributes[index], { size, type, normalized, stride, offset, buffer, integer });
}

for (const [count, name] of [[1, "vertexAttrib1f"], [2, "vertexAttrib2f"], [3, "vertexAttrib3f"], [4, "vertexAttrib4f"]]) {
  const set = (s, index, values) => {
    if (index >= 16 || values.length < count) return s.wrong();
    const all = new Float32Array([0, 0, 0, 1]);
    for (let i = 0; i < count; i++) all[i] = values[i];
    s.generic[index] = all;
  };
  buffers[name] = (s, index, ...values) => set(s, index, values);
  buffers[`${name}v`] = set;
}
buffers.vertexAttribI4i = buffers.vertexAttribI4iv = (s, index, ...v) => (index < 16 ? void (s.generic[index] = new Int32Array(v.length === 1 ? v[0] : v)) : s.wrong());
buffers.vertexAttribI4ui = buffers.vertexAttribI4uiv = (s, index, ...v) => (index < 16 ? void (s.generic[index] = new Uint32Array(v.length === 1 ? v[0] : v)) : s.wrong());

return { plain, buffers, among, isData, part, noOverload, vertexArray };
