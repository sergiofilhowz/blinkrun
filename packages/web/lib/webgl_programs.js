// Shaders, programs, uniforms and draws of WebGL, queries and syncs.
const { C, object } = library("webgl_state.js");
const { among, noOverload } = library("webgl_actions.js");
const { framebuffers, sidesAt, channels } = library("webgl_textures.js");
const glsl = library("webgl_shaders.js");

const programs = {
  shaderSource: (s, shader, text) => void (shader.source = text),
  getShaderSource: (s, shader) => shader.source,
  compileShader(s, shader) {
    const { shader: made, log } = glsl.compile(shader.source, shader.type === C.VERTEX_SHADER, s.version, s.extensions.keys());
    shader.made = made;
    shader.log = log;
  },
  getShaderInfoLog: (s, shader) => shader.log,
  getShaderParameter(s, shader, name) {
    switch (name) {
      case C.SHADER_TYPE: return shader.type;
      case C.COMPILE_STATUS: return shader.made !== null;
      case C.DELETE_STATUS: return shader.isGoing;
    }
    return s.bad(), null;
  },
  attachShader(s, program, shader) {
    if (program.shaders.some((other) => other.type === shader.type)) return s.refuse();
    program.shaders.push(shader);
  },
  detachShader(s, program, shader) {
    const place = program.shaders.indexOf(shader);
    if (place < 0) return s.refuse();
    program.shaders.splice(place, 1);
    if (shader.isGoing && !shader.isDeleted) shader.isDeleted = true;
  },
  getAttachedShaders: (s, program) => program.shaders.map(object),
  bindAttribLocation(s, program, index, name) {
    if (name.startsWith("gl_")) return s.refuse();
    if (index >= 16) return s.wrong();
    program.bound.set(name, index);
  },
  linkProgram(s, program) {
    const find = (type) => program.shaders.find((shader) => shader.type === type)?.made;
    const vertex = find(C.VERTEX_SHADER), fragment = find(C.FRAGMENT_SHADER);
    let result;
    if (vertex && fragment) result = glsl.link(vertex, fragment, program.bound);
    else result = { ok: false, log: "No compiled shaders.\n\0" };
    program.log = result.log;
    program.made = result.ok ? result : null;
    program.link = {};
    for (const u of result.uniforms ?? []) {
      u.link = program.link;
      u.values = Array.from({ length: u.size }, () => empty(u.type));
    }
  },
  validateProgram: (s, program) => void (program.isValid = program.made !== null),
  useProgram(s, program) {
    if (program && !program.made) return s.refuse();
    const before = s.program;
    s.program = program;
    if (before && before !== program && before.isGoing) before.isDeleted = true;
  },
  getProgramInfoLog: (s, program) => program.log,
  getProgramParameter(s, program, name) {
    switch (name) {
      case C.DELETE_STATUS: return program.isGoing;
      case C.LINK_STATUS: return program.made !== null;
      case C.VALIDATE_STATUS: return program.isValid;
      case C.ATTACHED_SHADERS: return program.shaders.length;
      case C.ACTIVE_ATTRIBUTES: return program.made?.attributes.length ?? 0;
      case C.ACTIVE_UNIFORMS: return program.made?.uniforms.length ?? 0;
    }
    if (s.modern) {
      switch (name) {
        case C.ACTIVE_UNIFORM_BLOCKS: return program.made?.blocks.length ?? 0;
        case C.TRANSFORM_FEEDBACK_VARYINGS: return program.varyings.length;
        case C.TRANSFORM_FEEDBACK_BUFFER_MODE: return program.varyingMode;
      }
    }
    return s.bad(), null;
  },
  getActiveUniform: (s, program, index) => active(s, program.made?.uniforms[index]),
  getActiveAttrib: (s, program, index) => active(s, program.made?.attributes[index]),
  getAttribLocation(s, program, name) {
    if (!program.made) return s.refuse(), -1;
    return program.made.attributes.find((a) => a.name === name)?.location ?? -1;
  },
  getFragDataLocation(s, program, name) {
    if (!program.made) return s.refuse(), -1;
    return program.shaders.find((shader) => shader.type === C.FRAGMENT_SHADER)?.made?.outputs.findIndex((o) => o.name === name) ?? -1;
  },
  getUniformLocation(s, program, name) {
    if (!program.made) return s.refuse(), null;
    const [, base, digits] = /^(.*?)(?:\[(\d+)\])?$/s.exec(name);
    const u = program.made.uniforms.find((u) => u.block < 0 && (u.name === name || u.name === `${base}[0]`));
    const element = u?.isArray ? +(digits ?? 0) : 0;
    if (!u || element >= u.size) return null;
    return s.location({ program, uniform: u, element });
  },
  getUniform(s, program, at) {
    if (at.program !== program || at.uniform.link !== program.link) return s.refuse(), null;
    const { type, values } = at.uniform, value = values[at.element];
    if (type.kind === "b") return value.length === 1 ? value[0] !== 0 : Array.from(value, (n) => n !== 0);
    return value.length === 1 ? value[0] : value.slice();
  },
  uniformBlockBinding(s, program, index, binding) {
    const block = program.made?.blocks[index];
    if (!block || binding >= 72) return s.wrong();
    block.binding = binding;
  },
  getUniformBlockIndex: (s, program, name) => {
    const index = program.made?.blocks.findIndex((block) => block.name === name) ?? -1;
    return index < 0 ? C.INVALID_INDEX : index;
  },
  getActiveUniformBlockName: (s, program, index) => program.made?.blocks[index]?.name ?? (s.wrong(), null),
  getActiveUniformBlockParameter(s, program, index, name) {
    const block = program.made?.blocks[index];
    if (!block) return s.wrong(), null;
    switch (name) {
      case C.UNIFORM_BLOCK_BINDING: return block.binding;
      case C.UNIFORM_BLOCK_DATA_SIZE: return block.size;
      case C.UNIFORM_BLOCK_ACTIVE_UNIFORMS: return block.members.length;
      case C.UNIFORM_BLOCK_ACTIVE_UNIFORM_INDICES: return new Uint32Array(block.members.map((name) => program.made.uniforms.findIndex((u) => u.name === name)));
      case C.UNIFORM_BLOCK_REFERENCED_BY_VERTEX_SHADER: return block.by[0];
      case C.UNIFORM_BLOCK_REFERENCED_BY_FRAGMENT_SHADER: return block.by[1];
    }
    return s.bad(), null;
  },
  getUniformIndices: (s, program, names) => Array.from(names, (name) => {
    const index = program.made?.uniforms.findIndex((u) => u.name === name || u.name === `${name}[0]`) ?? -1;
    return index < 0 ? C.INVALID_INDEX : index;
  }),
  getActiveUniforms(s, program, indices, name) {
    const found = Array.from(indices, (index) => program.made?.uniforms[index]);
    if (found.includes(undefined)) return s.wrong(), null;
    const read = {
      [C.UNIFORM_TYPE]: (u) => u.type.number, [C.UNIFORM_SIZE]: (u) => u.size, [C.UNIFORM_BLOCK_INDEX]: (u) => u.block, [C.UNIFORM_OFFSET]: (u) => u.offset ?? -1,
      [C.UNIFORM_ARRAY_STRIDE]: (u) => u.arrayStride ?? -1, [C.UNIFORM_MATRIX_STRIDE]: (u) => u.matrixStride ?? -1, [C.UNIFORM_IS_ROW_MAJOR]: () => false,
    }[name];
    return read ? found.map(read) : (s.bad(), null);
  },
  transformFeedbackVaryings(s, program, names, mode) {
    program.varyings = Array.from(names, String);
    program.varyingMode = mode;
  },
  getTransformFeedbackVarying(s, program, index) {
    const name = program.varyings[index];
    const output = program.shaders.find((shader) => shader.type === C.VERTEX_SHADER)?.made?.outputs.find((o) => o.name === name);
    if (name === undefined) return s.wrong(), null;
    return s.info({ name, size: 1, type: output ? glsl.types[output.type].number : C.FLOAT_VEC4 });
  },
};

const active = (s, found) => (found ? s.info({ name: found.name, size: found.size, type: found.type.number }) : (s.wrong(), null));

function empty(type) {
  const count = type.columns * type.rows;
  return type.kind === "f" ? new Float32Array(count) : type.kind === "u" ? new Uint32Array(count) : new Int32Array(count);
}

// ---- uniforms ---------------------------------------------------------------------------------------------------------

// `columns` and `rows` of what is given; `kind` f, i or u.
function give(s, at, kind, columns, rows, values, from, length) {
  if (at === null) return;
  const { program, uniform: u, element } = at;
  if (!s.program || s.program !== program || u.link !== program.link) return s.refuse();
  const { type } = u, count = columns * rows;
  const fits = type.kind === kind || type.kind === "b" || (type.kind === "s" && kind === "i");
  if (type.columns !== columns || type.rows !== rows || !fits) return s.refuse();
  const total = length || values.length - from;
  if (total < count || total % count !== 0 || from + total > values.length) return s.wrong();
  if (total > count && !u.isArray) return s.refuse();
  for (let i = 0; i < total / count && element + i < u.size; i++) {
    const target = u.values[element + i];
    for (let j = 0; j < count; j++) target[j] = type.kind === "b" ? (values[from + i * count + j] ? 1 : 0) : values[from + i * count + j];
  }
}

for (const kind of ["f", "i", "ui"]) {
  for (const count of [1, 2, 3, 4]) {
    const name = `uniform${count}${kind}`;
    programs[name] = (s, at, ...values) => give(s, at, kind[0], 1, count, values, 0, count);
    programs[`${name}v`] = (s, at, values, from = 0, length = 0) => give(s, at, kind[0], 1, count, list(s, `${name}v`, values), from >>> 0, length >>> 0);
  }
}
for (const [name, columns, rows] of [["2", 2, 2], ["3", 3, 3], ["4", 4, 4], ["2x3", 2, 3], ["2x4", 2, 4], ["3x2", 3, 2], ["3x4", 3, 4], ["4x2", 4, 2], ["4x3", 4, 3]]) {
  programs[`uniformMatrix${name}fv`] = (s, at, transpose, values, from = 0, length = 0) => {
    values = list(s, `uniformMatrix${name}fv`, values);
    if (transpose && !s.modern) return at ? s.wrong() : undefined;
    if (transpose) {
      const count = columns * rows;
      values = Float32Array.from(values, (_, i) => { const j = i % count; return values[i - j + (j % rows) * columns + Math.floor(j / rows)]; });
    }
    give(s, at, "f", columns, rows, values, from >>> 0, length >>> 0);
  };
}

function list(s, method, values) {
  if (ArrayBuffer.isView(values) || Array.isArray(values)) return values;
  if (values === null || typeof values !== "object" || !values[Symbol.iterator]) throw noOverload(method, s);
  return [...values];
}

// ---- draws ------------------------------------------------------------------------------------------------------------

const indexTypes = { [C.UNSIGNED_BYTE]: 1, [C.UNSIGNED_SHORT]: 2, [C.UNSIGNED_INT]: 4 };

// Whether a draw could happen; else the error it gives.
function mayDraw(s, mode, count, instances = 1) {
  if (count < 0 || instances < 0) return s.wrong(), false;
  const { program } = s;
  if (!program?.made) return s.refuse(), false;
  for (const block of program.made.blocks) if (!s.ranges.get(`${C.UNIFORM_BUFFER},${block.binding}`)?.record) return s.refuse(), false;
  if (mode > C.TRIANGLE_FAN) return s.bad(), false;
  if (!isWhole(s)) return false;
  if (s.vertices.attributes.some((a) => a.enabled && !a.buffer)) return s.refuse(), false;
  return true;
}

const isWhole = (s) => {
  if (framebuffers.checkFramebufferStatus(s, C.FRAMEBUFFER) === C.FRAMEBUFFER_COMPLETE) return true;
  return s.fail(C.INVALID_FRAMEBUFFER_OPERATION), false;
};

const draws = {
  drawArrays: (s, mode, first, count) => void (first < 0 ? s.wrong() : mayDraw(s, mode, count)),
  drawArraysInstanced: (s, mode, first, count, instances) => void (first < 0 ? s.wrong() : mayDraw(s, mode, count, instances)),
  drawElements: (s, mode, count, type, offset) => draws.drawElementsInstanced(s, mode, count, type, offset, 1),
  drawElementsInstanced(s, mode, count, type, offset, instances) {
    const width = indexTypes[type];
    if (!width || (width === 4 && !s.modern && !s.has("OES_element_index_uint"))) return s.bad();
    if (offset < 0) return s.wrong();
    if (!mayDraw(s, mode, count, instances)) return;
    const elements = s.vertices.elements;
    if (!elements || offset % width !== 0 || (count > 0 && offset + count * width > elements.bytes.length)) return s.refuse();
  },
  drawRangeElements: (s, mode, start, end, count, type, offset) => (end < start ? s.wrong() : draws.drawElements(s, mode, count, type, offset)),
  clear(s, mask) {
    if (mask & ~(C.COLOR_BUFFER_BIT | C.DEPTH_BUFFER_BIT | C.STENCIL_BUFFER_BIT)) return s.wrong();
    if (!isWhole(s) || !(mask & C.COLOR_BUFFER_BIT)) return;
    paint(s, s.params.get(C.COLOR_CLEAR_VALUE));
  },
  clearBufferfv(s, buffer, index, values, from = 0) {
    if (buffer === C.COLOR && index === 0 && isWhole(s)) paint(s, list(s, "clearBufferfv", values).slice(from, from + 4));
    else if (buffer !== C.COLOR && buffer !== C.DEPTH) s.bad();
  },
  readPixels(s, x, y, width, height, format, type, into, from = 0) {
    if (width < 0 || height < 0) return s.wrong();
    if (channels[format] === undefined) return s.bad();
    if (!isWhole(s)) return;
    const count = width * height * 4;
    let out;
    if (s.modern && typeof into === "number") {
      const pack = s.bufferAt(C.PIXEL_PACK_BUFFER);
      if (!pack || into + count > pack.bytes.length) return s.refuse();
      out = pack.bytes.subarray(into);
    } else {
      if (into === null || into === undefined) return s.wrong();
      if (!ArrayBuffer.isView(into)) throw noOverload("readPixels", s);
      if (type === C.UNSIGNED_BYTE && !(into instanceof Uint8Array || into instanceof Uint8ClampedArray)) return s.refuse();
      if (type === C.FLOAT && !(into instanceof Float32Array)) return s.refuse();
      if (type !== C.UNSIGNED_BYTE && type !== C.FLOAT) return s.bad();
      out = into.subarray(from);
      if (out.length < count) return s.refuse();
    }
    const most = type === C.FLOAT ? 1 : 255;
    if (s.reading) {
      const attachment = s.reading.points.get(C.COLOR_ATTACHMENT0), flat = attachment?.record.flat;
      const sides = attachment && sidesAt(attachment);
      for (let i = 0; i < width * height; i++) {
        const px = x + (i % width), py = y + Math.floor(i / width);
        if (px < 0 || py < 0 || px >= (sides?.width ?? 0) || py >= (sides?.height ?? 0)) continue;
        for (let c = 0; c < 4; c++) out[i * 4 + c] = flat ? (most === 1 ? flat[c] : Math.round(clamp(flat[c]) * 255)) : 0;
      }
      return;
    }
    // Its rows go up.
    const sides = s.sides(), found = internals.glRead(s.canvas, x, sides.height - y - height, width, height);
    for (let row = 0; row < height; row++) {
      for (let i = 0; i < width; i++) {
        const px = x + i, py = y + row;
        if (px < 0 || py < 0 || px >= sides.width || py >= sides.height) continue;
        const a = (row * width + i) * 4, b = ((height - 1 - row) * width + i) * 4;
        for (let c = 0; c < 4; c++) out[a + c] = most === 1 ? found[b + c] / 255 : found[b + c];
      }
    }
  },
};

const clamp = (n) => Math.min(1, Math.max(0, n)) || 0;

// Gives a colour to all that a clear reaches.
function paint(s, color) {
  const mask = s.params.get(C.COLOR_WRITEMASK);
  if (!mask[0] && !mask[1] && !mask[2] && !mask[3]) return;
  const { width, height } = s.sides();
  let [left, bottom, wide, high] = [0, 0, width, height];
  const isCut = s.params.get(C.SCISSOR_TEST);
  if (isCut) [left, bottom, wide, high] = s.params.get(C.SCISSOR_BOX);
  if (s.drawing) {
    for (const [point, attachment] of s.drawing.points) {
      if (point < C.COLOR_ATTACHMENT0 || point >= C.COLOR_ATTACHMENT0 + 6) continue;
      const sides = sidesAt(attachment);
      if (!isCut || (left <= 0 && bottom <= 0 && left + wide >= sides.width && bottom + high >= sides.height)) attachment.record.flat = [...color];
    }
    return;
  }
  const [r, g, b, a] = Array.from(color, clamp), alpha = s.attributes.alpha ? a : 1;
  internals.glPaint(s.canvas, left, height - bottom - high, wide, high, r, g, b, alpha, s.attributes.premultipliedAlpha);
}

// ---- queries, syncs, feedback -----------------------------------------------------------------------------------------

const queryTargets = among("ANY_SAMPLES_PASSED", "ANY_SAMPLES_PASSED_CONSERVATIVE", "TRANSFORM_FEEDBACK_PRIMITIVES_WRITTEN");
const queries = {
  beginQuery(s, target, query) {
    if (!queryTargets.has(target)) return s.bad();
    if (s.queries.get(target) || (query.target && query.target !== target)) return s.refuse();
    query.target = target;
    query.wasBound = true;
    s.queries.set(target, query);
  },
  endQuery(s, target) {
    if (!queryTargets.has(target)) return s.bad();
    const query = s.queries.get(target);
    if (!query) return s.refuse();
    s.queries.delete(target);
    // The answer never comes in the task that asked.
    query.isReady = false;
    internals.later(() => { query.isReady = true; });
  },
  getQuery: (s, target, name) => (queryTargets.has(target) && name === C.CURRENT_QUERY ? object(s.queries.get(target)) : (s.bad(), null)),
  getQueryParameter(s, query, name) {
    if (!query.target || s.queries.get(query.target) === query) return s.refuse(), null;
    if (name === C.QUERY_RESULT_AVAILABLE) return query.isReady;
    if (name === C.QUERY_RESULT) return 0;
    return s.bad(), null;
  },
  fenceSync(s, condition, flags) {
    if (condition !== C.SYNC_GPU_COMMANDS_COMPLETE) return s.bad(), null;
    if (flags !== 0) return s.wrong(), null;
    const sync = s.make("Sync", { isReady: false });
    internals.later(() => { sync.isReady = true; });
    return sync.object;
  },
  clientWaitSync: (s, sync) => (sync.isReady ? C.ALREADY_SIGNALED : C.TIMEOUT_EXPIRED),
  getSyncParameter(s, sync, name) {
    switch (name) {
      case C.OBJECT_TYPE: return C.SYNC_FENCE;
      case C.SYNC_STATUS: return sync.isReady ? C.SIGNALED : C.UNSIGNALED;
      case C.SYNC_CONDITION: return C.SYNC_GPU_COMMANDS_COMPLETE;
      case C.SYNC_FLAGS: return 0;
    }
    return s.bad(), null;
  },
  bindTransformFeedback(s, target, record) {
    if (target !== C.TRANSFORM_FEEDBACK) return s.bad();
    if (record) record.wasBound = true;
    s.feedback = record;
  },
  beginTransformFeedback(s) {
    if (s.params.get(C.TRANSFORM_FEEDBACK_ACTIVE) || !s.program?.varyings.length) return s.refuse();
    s.params.set(C.TRANSFORM_FEEDBACK_ACTIVE, true);
  },
  endTransformFeedback: (s) => (s.params.get(C.TRANSFORM_FEEDBACK_ACTIVE) ? void s.params.set(C.TRANSFORM_FEEDBACK_ACTIVE, false) : s.refuse()),
  pauseTransformFeedback: (s) => void s.params.set(C.TRANSFORM_FEEDBACK_PAUSED, true),
  resumeTransformFeedback: (s) => void s.params.set(C.TRANSFORM_FEEDBACK_PAUSED, false),
};

return { programs, draws, queries };
