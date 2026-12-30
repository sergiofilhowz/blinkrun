// Textures, samplers, renderbuffers and framebuffers of WebGL: their sizes and settings. Of what is drawn only plain colours are
// kept: `flat` is the colour that a whole attachment was cleared to.
const { C, copy, object } = library("webgl_state.js");
const { among, isData, noOverload } = library("webgl_actions.js");

const oldTargets = among("TEXTURE_2D", "TEXTURE_CUBE_MAP"), newTargets = among("TEXTURE_3D", "TEXTURE_2D_ARRAY");
const isTarget = (s, target) => oldTargets.has(target) || (s.modern && newTargets.has(target));
const isImage = (s, target) => target === C.TEXTURE_2D || (target >= C.TEXTURE_CUBE_MAP_POSITIVE_X && target <= C.TEXTURE_CUBE_MAP_NEGATIVE_Z) || (s.modern && newTargets.has(target));
const settings = {
  [C.TEXTURE_MAG_FILTER]: C.LINEAR, [C.TEXTURE_MIN_FILTER]: C.NEAREST_MIPMAP_LINEAR, [C.TEXTURE_WRAP_S]: C.REPEAT, [C.TEXTURE_WRAP_T]: C.REPEAT,
};
const newSettings = {
  [C.TEXTURE_WRAP_R]: C.REPEAT, [C.TEXTURE_BASE_LEVEL]: 0, [C.TEXTURE_MAX_LEVEL]: 1000, [C.TEXTURE_MIN_LOD]: -1000, [C.TEXTURE_MAX_LOD]: 1000,
  [C.TEXTURE_COMPARE_MODE]: C.NONE, [C.TEXTURE_COMPARE_FUNC]: C.LEQUAL,
};
const readOnly = { [C.TEXTURE_IMMUTABLE_FORMAT]: false, [C.TEXTURE_IMMUTABLE_LEVELS]: 0 };
const ANISOTROPY = 34046;
const wraps = among("REPEAT", "CLAMP_TO_EDGE", "MIRRORED_REPEAT");
const filters = among("NEAREST", "LINEAR", "NEAREST_MIPMAP_NEAREST", "LINEAR_MIPMAP_NEAREST", "NEAREST_MIPMAP_LINEAR", "LINEAR_MIPMAP_LINEAR");

function setting(s, name) {
  if (name === ANISOTROPY) return s.has("EXT_texture_filter_anisotropic") ? 1 : undefined;
  return settings[name] ?? (s.modern ? newSettings[name] : undefined);
}

function set(s, record, name, value) {
  if (setting(s, name) === undefined) return s.bad();
  const isWrap = name === C.TEXTURE_WRAP_S || name === C.TEXTURE_WRAP_T || name === C.TEXTURE_WRAP_R;
  if (isWrap && !wraps.has(value) && !(value === 34627 && s.has("EXT_texture_mirror_clamp_to_edge"))) return s.bad();
  if ((name === C.TEXTURE_MIN_FILTER && !filters.has(value)) || (name === C.TEXTURE_MAG_FILTER && value !== C.NEAREST && value !== C.LINEAR)) return s.bad();
  if (name === ANISOTROPY && !(value >= 1)) return s.wrong();
  record.settings.set(name, value);
}

function get(s, record, name) {
  const value = record.settings.get(name) ?? setting(s, name) ?? (s.modern && record.levels ? readOnly[name] : undefined);
  if (value === undefined) return s.bad(), null;
  return value;
}

const kinds = among("UNSIGNED_BYTE", "UNSIGNED_SHORT_5_6_5", "UNSIGNED_SHORT_4_4_4_4", "UNSIGNED_SHORT_5_5_5_1", "BYTE", "UNSIGNED_SHORT", "SHORT",
  "UNSIGNED_INT", "INT", "HALF_FLOAT", "FLOAT", "UNSIGNED_INT_2_10_10_10_REV", "UNSIGNED_INT_10F_11F_11F_REV", "UNSIGNED_INT_5_9_9_9_REV",
  "UNSIGNED_INT_24_8", "FLOAT_32_UNSIGNED_INT_24_8_REV");
const packed = among("UNSIGNED_SHORT_5_6_5", "UNSIGNED_SHORT_4_4_4_4", "UNSIGNED_SHORT_5_5_5_1");
const channels = { [C.ALPHA]: 1, [C.LUMINANCE]: 1, [C.LUMINANCE_ALPHA]: 2, [C.RGB]: 3, [C.RGBA]: 4, [C.RED]: 1, [C.RED_INTEGER]: 1, [C.RG]: 2, [C.RG_INTEGER]: 2,
  [C.RGB_INTEGER]: 3, [C.RGBA_INTEGER]: 4, [C.DEPTH_COMPONENT]: 1, [C.DEPTH_STENCIL]: 1, 35904: 3, 35906: 4 };
const widths = { [C.UNSIGNED_BYTE]: 1, [C.BYTE]: 1, [C.UNSIGNED_SHORT]: 2, [C.SHORT]: 2, [C.HALF_FLOAT]: 2, 36193: 2, [C.FLOAT]: 4, [C.INT]: 4, [C.UNSIGNED_INT]: 4 };

// How many bytes a picture takes in the array it comes from.
function sizeOf(s, width, height, depth, format, type) {
  const one = packed.has(type) ? 2 : (widths[type] ? channels[format] * widths[type] : 4);
  const align = s.params.get(C.UNPACK_ALIGNMENT), row = (s.params.get(C.UNPACK_ROW_LENGTH) || width) * one;
  const step = Math.ceil(row / align) * align;
  return width && height && depth ? step * (height * depth - 1) + width * one : 0;
}

// Workers have no such elements.
const imageSide = (name) => window.HTMLImageElement ? Object.getOwnPropertyDescriptor(window.HTMLImageElement.prototype, name) : {};
const { get: imageWidth } = imageSide("naturalWidth");
const { get: imageHeight } = imageSide("naturalHeight");

function sidesOf(source, method, s) {
  if (source === null || typeof source !== "object") throw noOverload(method, s);
  switch (internals.classOf(source)) {
    case "HTMLImageElement": return [imageWidth.call(source), imageHeight.call(source)];
    case "HTMLVideoElement": return [source.videoWidth, source.videoHeight];
    case "HTMLCanvasElement": case "OffscreenCanvas": case "ImageBitmap": case "ImageData": return [source.width, source.height];
  }
  throw noOverload(method, s);
}

function store(s, target, level, format, width, height, depth) {
  const record = s.texture(target);
  if (!isImage(s, target)) return s.bad();
  if (!record || record.isFixed) return s.refuse();
  if (level < 0 || level > 14 || width < 0 || height < 0 || depth < 0 || width > 8192 || height > 8192 || depth > 2048) return s.wrong();
  record.levels.set(`${target},${level}`, { width, height, depth, format });
}

function image(method, s, args, flat) {
  // Without sizes the picture says how large it is.
  const isShort = flat && args.length === 6;
  if (!isShort && args.length < (flat ? 9 : 10)) throw noOverload(method, s);
  const [target, level, inside] = args;
  let width, height, depth = 1, format, type, source, offset = 0;
  if (isShort) {
    [, , , format, type, source] = args;
    [width, height] = sidesOf(source, method, s);
  } else {
    [width, height] = [args[3] | 0, args[4] | 0];
    if (!flat) depth = args[5] | 0;
    [format, type, source, offset = 0] = args.slice(flat ? 6 : 7);
  }
  format >>>= 0;
  type >>>= 0;
  if (channels[format] === undefined || !(kinds.has(type) || type === 36193)) return s.bad();
  if (!s.modern && inside !== format) return s.refuse();
  if (!isShort && source !== null && typeof source === "object" && isData(source)) {
    const elements = source.BYTES_PER_ELEMENT ?? 1;
    if (source.byteLength - offset * elements < sizeOf(s, width, height, depth, format, type)) return s.refuse();
  } else if (!isShort && source !== null && typeof source === "object") {
    sidesOf(source, method, s);
  }
  store(s, target >>> 0, level | 0, inside >>> 0, width, height, depth);
}

function change(method, s, args, flat) {
  const isShort = flat && args.length === 7;
  if (!isShort && args.length < (flat ? 9 : 11)) throw noOverload(method, s);
  const target = args[0] >>> 0, level = args[1] | 0;
  const at = args.slice(2, flat ? 4 : 5).map((n) => n | 0);
  if (!isImage(s, target)) return s.bad();
  const found = s.texture(target)?.levels.get(`${target},${level}`);
  if (!found) return s.refuse();
  const sides = isShort ? sidesOf(args[6], method, s) : args.slice(flat ? 4 : 5, flat ? 6 : 8).map((n) => n | 0);
  const most = [found.width, found.height, found.depth];
  if (at.some((n, i) => n < 0 || (sides[i] ?? 1) < 0 || n + (sides[i] ?? 1) > most[i])) return s.wrong();
}

const textures = {
  activeTexture: (s, unit) => (unit >= C.TEXTURE0 && unit < C.TEXTURE0 + 64 ? void (s.unit = unit - C.TEXTURE0) : s.bad()),
  bindTexture(s, target, record) {
    if (!isTarget(s, target)) return s.bad();
    if (record) {
      if (record.target && record.target !== target) return s.refuse();
      record.target = target;
      record.wasBound = true;
    }
    s.units[s.unit].textures.set(target, record);
  },
  texParameteri: (s, target, name, value) => textures.texParameterf(s, target, name, value),
  texParameterf(s, target, name, value) {
    if (!isTarget(s, target)) return s.bad();
    const record = s.texture(target);
    return record ? set(s, record, name, value) : s.refuse();
  },
  getTexParameter(s, target, name) {
    if (!isTarget(s, target)) return s.bad(), null;
    const record = s.texture(target);
    return record ? get(s, record, name) : (s.refuse(), null);
  },
  texImage2D: (s, ...args) => image("texImage2D", s, args, true),
  texImage3D: (s, ...args) => image("texImage3D", s, args, false),
  texSubImage2D: (s, ...args) => change("texSubImage2D", s, args, true),
  texSubImage3D: (s, ...args) => change("texSubImage3D", s, args, false),
  texStorage2D: (s, target, levels, format, width, height) => textures.texStorage3D(s, target, levels, format, width, height, 1),
  texStorage3D(s, target, levels, format, width, height, depth) {
    if (!isTarget(s, target)) return s.bad();
    if (levels < 1 || width < 1 || height < 1 || depth < 1) return s.wrong();
    const record = s.texture(target);
    if (!record || record.isFixed || levels > Math.floor(Math.log2(Math.max(width, height, target === C.TEXTURE_3D ? depth : 1))) + 1) return s.refuse();
    const sides = target === C.TEXTURE_CUBE_MAP ? [0, 1, 2, 3, 4, 5].map((i) => C.TEXTURE_CUBE_MAP_POSITIVE_X + i) : [target];
    for (const side of sides) {
      for (let level = 0; level < levels; level++) store(s, side, level, format, Math.max(1, width >> level), Math.max(1, height >> level), target === C.TEXTURE_3D ? Math.max(1, depth >> level) : depth);
    }
    record.isFixed = true;
    record.settings.set(C.TEXTURE_IMMUTABLE_FORMAT, true);
    record.settings.set(C.TEXTURE_IMMUTABLE_LEVELS, levels);
  },
  compressedTexImage2D: (s, target, level, format, width, height) => (s.formats.includes(format) ? store(s, target, level, format, width, height, 1) : s.bad()),
  compressedTexImage3D: (s, target, level, format, width, height, depth) => (s.formats.includes(format) ? store(s, target, level, format, width, height, depth) : s.bad()),
  copyTexImage2D: (s, target, level, format, x, y, width, height) => store(s, target, level, format, width, height, 1),
  generateMipmap(s, target) {
    if (!isTarget(s, target)) return s.bad();
    const record = s.texture(target);
    const side = target === C.TEXTURE_CUBE_MAP ? C.TEXTURE_CUBE_MAP_POSITIVE_X : target;
    if (!record?.levels.has(`${side},0`)) return s.refuse();
  },
  bindSampler(s, unit, record) {
    if (unit >= 64) return s.wrong();
    s.units[unit].sampler = record;
  },
  samplerParameteri: (s, record, name, value) => set(s, record, name, value),
  samplerParameterf: (s, record, name, value) => set(s, record, name, value),
  getSamplerParameter: (s, record, name) => get(s, record, name),
};

// ---- renderbuffers and framebuffers -----------------------------------------------------------------------------------

const frames = among("FRAMEBUFFER"), newFrames = among("DRAW_FRAMEBUFFER", "READ_FRAMEBUFFER");
const isFrame = (s, target) => frames.has(target) || (s.modern && newFrames.has(target));
const isPoint = (point) => (point >= C.COLOR_ATTACHMENT0 && point < C.COLOR_ATTACHMENT0 + 6) || point === C.DEPTH_ATTACHMENT || point === C.STENCIL_ATTACHMENT || point === C.DEPTH_STENCIL_ATTACHMENT;
const bits = {
  [C.RENDERBUFFER_RED_SIZE]: 0, [C.RENDERBUFFER_GREEN_SIZE]: 1, [C.RENDERBUFFER_BLUE_SIZE]: 2, [C.RENDERBUFFER_ALPHA_SIZE]: 3, [C.RENDERBUFFER_DEPTH_SIZE]: 4, [C.RENDERBUFFER_STENCIL_SIZE]: 5,
};
const formats = {
  [C.RGBA4]: [4, 4, 4, 4, 0, 0], [C.RGB565]: [5, 6, 5, 0, 0, 0], [C.RGB5_A1]: [5, 5, 5, 1, 0, 0], [C.DEPTH_COMPONENT16]: [0, 0, 0, 0, 16, 0],
  [C.STENCIL_INDEX8]: [0, 0, 0, 0, 0, 8], [C.DEPTH_STENCIL]: [0, 0, 0, 0, 24, 8], [C.DEPTH24_STENCIL8]: [0, 0, 0, 0, 24, 8], [C.DEPTH_COMPONENT24]: [0, 0, 0, 0, 24, 0],
  [C.DEPTH_COMPONENT32F]: [0, 0, 0, 0, 32, 0], [C.DEPTH32F_STENCIL8]: [0, 0, 0, 0, 32, 8], [C.RGB8]: [8, 8, 8, 0, 0, 0], [C.R8]: [8, 0, 0, 0, 0, 0], [C.RG8]: [8, 8, 0, 0, 0, 0],
};

function sidesAt(attachment) {
  if (attachment.isTexture) return attachment.record.levels.get(`${attachment.face},${attachment.level}`);
  return attachment.record.width ? attachment.record : null;
}

function attach(s, target, point, attachment) {
  if (!isFrame(s, target) || !isPoint(point)) return s.bad();
  const frame = s.framebuffer(target);
  if (!frame) return s.refuse();
  if (attachment) frame.points.set(point, attachment);
  else frame.points.delete(point);
}

const framebuffers = {
  bindRenderbuffer(s, target, record) {
    if (target !== C.RENDERBUFFER) return s.bad();
    if (record) record.wasBound = true;
    s.renderbuffer = record;
  },
  renderbufferStorage: (s, target, format, width, height) => framebuffers.renderbufferStorageMultisample(s, target, 0, format, width, height),
  renderbufferStorageMultisample(s, target, samples, format, width, height) {
    if (target !== C.RENDERBUFFER) return s.bad();
    if (width < 0 || height < 0 || width > 8192 || height > 8192 || samples < 0) return s.wrong();
    if (!s.renderbuffer || samples > 4) return s.refuse();
    Object.assign(s.renderbuffer, { width, height, format, samples });
  },
  getRenderbufferParameter(s, target, name) {
    if (target !== C.RENDERBUFFER) return s.bad(), null;
    const record = s.renderbuffer;
    if (!record) return s.refuse(), null;
    switch (name) {
      case C.RENDERBUFFER_WIDTH: return record.width;
      case C.RENDERBUFFER_HEIGHT: return record.height;
      case C.RENDERBUFFER_INTERNAL_FORMAT: return record.format;
      case C.RENDERBUFFER_SAMPLES: if (s.modern) return record.samples; break;
      default: if (bits[name] !== undefined) return record.width ? (formats[record.format] ?? [8, 8, 8, 8, 0, 0])[bits[name]] : 0;
    }
    return s.bad(), null;
  },
  getInternalformatParameter: (s, target, format, name) => (target === C.RENDERBUFFER && name === C.SAMPLES ? new Int32Array([4]) : (s.bad(), null)),
  bindFramebuffer(s, target, record) {
    if (!isFrame(s, target)) return s.bad();
    if (record) record.wasBound = true;
    if (target !== C.READ_FRAMEBUFFER) s.drawing = record;
    if (target !== C.DRAW_FRAMEBUFFER) s.reading = record;
  },
  framebufferRenderbuffer(s, target, point, kind, record) {
    if (kind !== C.RENDERBUFFER) return s.bad();
    return attach(s, target, point, record && { record, isTexture: false });
  },
  framebufferTexture2D(s, target, point, kind, record, level) {
    if (!isImage(s, kind)) return s.bad();
    if (record && (record.target === C.TEXTURE_2D) !== (kind === C.TEXTURE_2D)) return s.refuse();
    if (level !== 0 && !s.modern && !s.has("OES_fbo_render_mipmap")) return s.wrong();
    return attach(s, target, point, record && { record, isTexture: true, face: kind, level });
  },
  framebufferTextureLayer: (s, target, point, record, level, layer) => attach(s, target, point, record && { record, isTexture: true, face: record.target, level, layer }),
  checkFramebufferStatus(s, target) {
    if (!isFrame(s, target)) return s.bad(), 0;
    const frame = s.framebuffer(target);
    if (!frame) return C.FRAMEBUFFER_COMPLETE;
    if (frame.points.size === 0) return C.FRAMEBUFFER_INCOMPLETE_MISSING_ATTACHMENT;
    let first = null;
    for (const attachment of frame.points.values()) {
      const sides = sidesAt(attachment);
      if (!sides?.width || !sides.height) return C.FRAMEBUFFER_INCOMPLETE_ATTACHMENT;
      first ??= sides;
      if (!s.modern && (sides.width !== first.width || sides.height !== first.height)) return C.FRAMEBUFFER_INCOMPLETE_DIMENSIONS;
    }
    return C.FRAMEBUFFER_COMPLETE;
  },
  getFramebufferAttachmentParameter(s, target, point, name) {
    if (!isFrame(s, target)) return s.bad(), null;
    const frame = s.framebuffer(target);
    if (!frame) {
      if (!s.modern) return s.refuse(), null;
      if (point !== C.BACK && point !== C.DEPTH && point !== C.STENCIL) return s.bad(), null;
      if (name === C.FRAMEBUFFER_ATTACHMENT_OBJECT_TYPE) return C.FRAMEBUFFER_DEFAULT;
      return name === C.FRAMEBUFFER_ATTACHMENT_COLOR_ENCODING ? C.LINEAR : 8;
    }
    if (!isPoint(point)) return s.bad(), null;
    const attachment = frame.points.get(point);
    if (name === C.FRAMEBUFFER_ATTACHMENT_OBJECT_TYPE) return attachment ? (attachment.isTexture ? C.TEXTURE : C.RENDERBUFFER) : C.NONE;
    if (!attachment) return name === C.FRAMEBUFFER_ATTACHMENT_OBJECT_NAME && s.modern ? null : (s.modern ? s.refuse() : s.bad(), null);
    switch (name) {
      case C.FRAMEBUFFER_ATTACHMENT_OBJECT_NAME: return object(attachment.record);
      case C.FRAMEBUFFER_ATTACHMENT_TEXTURE_LEVEL: if (attachment.isTexture) return attachment.level; break;
      case C.FRAMEBUFFER_ATTACHMENT_TEXTURE_CUBE_MAP_FACE: if (attachment.isTexture) return attachment.face === C.TEXTURE_2D ? 0 : attachment.face; break;
      case C.FRAMEBUFFER_ATTACHMENT_TEXTURE_LAYER: if (attachment.isTexture) return attachment.layer ?? 0; break;
      case C.FRAMEBUFFER_ATTACHMENT_COLOR_ENCODING: return C.LINEAR;
      case C.FRAMEBUFFER_ATTACHMENT_COMPONENT_TYPE: return C.UNSIGNED_NORMALIZED;
      case C.FRAMEBUFFER_ATTACHMENT_RED_SIZE: case C.FRAMEBUFFER_ATTACHMENT_GREEN_SIZE: case C.FRAMEBUFFER_ATTACHMENT_BLUE_SIZE: case C.FRAMEBUFFER_ATTACHMENT_ALPHA_SIZE: return 8;
      case C.FRAMEBUFFER_ATTACHMENT_DEPTH_SIZE: case C.FRAMEBUFFER_ATTACHMENT_STENCIL_SIZE: return 0;
    }
    return s.bad(), null;
  },
  drawBuffers(s, list) {
    list.forEach((buffer, i) => s.params.set(C.DRAW_BUFFER0 + i, buffer));
  },
  readBuffer: (s, buffer) => void s.params.set(C.READ_BUFFER, buffer),
};

return { textures, framebuffers, sidesAt, channels, copy };
