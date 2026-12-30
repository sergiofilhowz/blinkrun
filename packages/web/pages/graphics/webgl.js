// A context of WebGL: what it answers, what its programs tell, its errors.
(async () => {
const out = {}
const put = (name, f) => { try { out[name] = f() } catch (e) { out[name] = e.name + ': ' + e.message } }
const canvas = document.createElement('canvas')
const gl = canvas.getContext('webgl2', { alpha: false, stencil: true })
const show = (v) => v === null || typeof v !== 'object' ? v : ArrayBuffer.isView(v) ? [v.constructor.name, ...v] : Array.isArray(v) ? v : Object.prototype.toString.call(v)
const err = () => { const e = gl.getError(); for (const k in WebGL2RenderingContext) if (k.startsWith('INVALID') || k === 'OUT_OF_MEMORY' || k === 'NO_ERROR' || k === 'CONTEXT_LOST_WEBGL') if (gl[k] === e) return k; return e }
put('same', () => [canvas.getContext('webgl2') === gl, canvas.getContext('webgl'), canvas.getContext('2d'), gl.canvas === canvas])
put('kinds', () => [Object.prototype.toString.call(gl), gl instanceof WebGL2RenderingContext, gl instanceof WebGLRenderingContext, typeof WebGLRenderingContext, WebGLRenderingContext.TRIANGLES, gl.TRIANGLES, WebGL2RenderingContext.prototype.TRIANGLES])
put('illegal', () => new WebGLRenderingContext())
put('illegal_buffer', () => new WebGLBuffer())
put('old', () => { const c = document.createElement('canvas'); const g = c.getContext('experimental-webgl'); return [Object.prototype.toString.call(g), c.getContext('webgl') === g, 'texImage3D' in g, g.TEXTURE_3D] })
put('attributes', () => gl.getContextAttributes())
put('chain', () => { const names = []; for (let p = gl.createBuffer(); p; p = Object.getPrototypeOf(p)) names.push(p.constructor.name); return names })
put('size', () => { canvas.width = 40; canvas.height = 20; return [gl.drawingBufferWidth, gl.drawingBufferHeight, show(gl.getParameter(gl.VIEWPORT))] })

const vertex = `#version 300 es
precision highp float;
#define COUNT 3
#ifdef USE_SKIN
in vec4 skin;
#endif
struct Light { vec3 color; float power; };
uniform Light lights[2];
uniform mat4 view;
uniform float weights[COUNT];
uniform vec4 unused;
layout(location = 2) in vec3 position;
in vec2 uv; // not in mat3 comment;
in vec4 never;
out vec2 vUv;
layout(std140) uniform Camera { mat4 projection; vec3 eye; } camera;
/* uniform float commented; */
void main() { vUv = uv; float s = 0.0; for (int i = 0; i < COUNT; i++) s += weights[i];
  gl_Position = camera.projection * view * vec4(position + lights[0].color * lights[1].power * s, 1.0); }`
const fragment = `#version 300 es
precision mediump float;
uniform sampler2D map, other;
uniform samplerCube sky;
uniform bool on;
uniform ivec2 grid;
in vec2 vUv;
out vec4 color;
void main() { color = texture(map, vUv) + texture(sky, vec3(vUv, 1.0)); if (on) color.r = float(grid.x); }`
const shader = (kind, text) => { const s = gl.createShader(kind); gl.shaderSource(s, text); gl.compileShader(s); return s }
const v = shader(gl.VERTEX_SHADER, vertex), f = shader(gl.FRAGMENT_SHADER, fragment), p = gl.createProgram()
put('shader', () => [gl.getShaderParameter(v, gl.COMPILE_STATUS), gl.getShaderInfoLog(v), gl.getShaderParameter(f, gl.SHADER_TYPE), gl.getShaderSource(v) === vertex, gl.getShaderParameter(v, gl.DELETE_STATUS)])
put('unlinked', () => [gl.getProgramParameter(p, gl.LINK_STATUS), gl.getProgramInfoLog(p), gl.getUniformLocation(p, 'view'), err(), gl.useProgram(p), err()])
gl.attachShader(p, v); gl.attachShader(p, f); gl.linkProgram(p)
put('linked', () => [gl.getProgramParameter(p, gl.LINK_STATUS), gl.getProgramInfoLog(p), gl.getProgramParameter(p, gl.ACTIVE_UNIFORMS), gl.getProgramParameter(p, gl.ACTIVE_ATTRIBUTES), gl.getProgramParameter(p, gl.ACTIVE_UNIFORM_BLOCKS), gl.getProgramParameter(p, gl.ATTACHED_SHADERS), gl.getProgramParameter(p, gl.VALIDATE_STATUS), gl.getAttachedShaders(p).length])
const all = []
for (let i = 0; i < gl.getProgramParameter(p, gl.ACTIVE_UNIFORMS); i++) { const u = gl.getActiveUniform(p, i); all.push([u.name, u.size, u.type]) }
out.uniforms = all.sort()
const attributes = []
for (let i = 0; i < gl.getProgramParameter(p, gl.ACTIVE_ATTRIBUTES); i++) { const u = gl.getActiveAttrib(p, i); attributes.push([u.name, u.size, u.type, Object.prototype.toString.call(u)]) }
out.attribs = attributes.sort()
put('attrib_at', () => [gl.getAttribLocation(p, 'position'), gl.getAttribLocation(p, 'uv') >= 0, gl.getAttribLocation(p, 'never'), gl.getAttribLocation(p, 'nothing')])
put('locations', () => ['view', 'unused', 'weights', 'weights[0]', 'weights[1]', 'weights[9]', 'lights[1].power', 'lights[1]', 'map', 'other', 'projection', 'camera', 'on'].map((n) => show(gl.getUniformLocation(p, n))))
put('block', () => [gl.getUniformBlockIndex(p, 'Camera'), gl.getActiveUniformBlockName(p, 0), gl.getActiveUniformBlockParameter(p, 0, gl.UNIFORM_BLOCK_DATA_SIZE), gl.getActiveUniformBlockParameter(p, 0, gl.UNIFORM_BLOCK_ACTIVE_UNIFORMS), gl.getUniformBlockIndex(p, 'No')])
put('no_program', () => { gl.uniform1f(gl.getUniformLocation(p, 'weights'), 1); return err() })
gl.useProgram(p)
const at = (n) => gl.getUniformLocation(p, n)
put('uniform_values', () => {
  gl.uniform1fv(at('weights'), [1, 2, 3]); gl.uniform1i(at('map'), 3); gl.uniform1i(at('on'), 7); gl.uniform2i(at('grid'), 4, 5); gl.uniform3f(at('lights[0].color'), 1, 0.5, 0.25)
  gl.uniformMatrix4fv(at('view'), false, new Float32Array(16).fill(2))
  return [err(), ...['weights[0]', 'weights[2]', 'map', 'on', 'grid', 'lights[0].color', 'view', 'sky'].map((n) => show(gl.getUniform(p, at(n))))]
})
put('uniform_errors', () => { const r = []; gl.uniform1i(at('view'), 1); r.push(err()); gl.uniform2f(at('weights'), 1, 2); r.push(err()); gl.uniform1f(null, 1); r.push(err()); gl.uniform1fv(at('weights'), []); r.push(err()); gl.uniformMatrix4fv(at('view'), true, new Float32Array(16)); r.push(err()); gl.uniform1f(at('map'), 1); r.push(err()); return r })
put('uniform_type', () => gl.uniform1f({}, 1))
put('broken', () => { const s = shader(gl.FRAGMENT_SHADER, 'void main() { gl_FragColor = '); return [gl.getShaderParameter(s, gl.COMPILE_STATUS), gl.getShaderInfoLog(s) !== ''] })
put('empty', () => { const q = gl.createProgram(); gl.linkProgram(q); return [gl.getProgramParameter(q, gl.LINK_STATUS), gl.getProgramInfoLog(q)] })

put('enum', () => { gl.enable(12345); const a = err(), b = err(); return [a, b, gl.getParameter(12345), err(), gl.bindBuffer(1, null), err(), gl.createShader(5), err(), gl.drawArrays(99, 0, 3), err()] })
put('state', () => { gl.enable(gl.BLEND); gl.blendFunc(gl.SRC_ALPHA, gl.ONE_MINUS_SRC_ALPHA); gl.blendEquation(gl.MAX); gl.clearColor(0.1, 0.5, 2, 1); gl.viewport(1, 2, 3, 4); gl.scissor(5, 6, 7, 8); gl.depthFunc(gl.GREATER); gl.colorMask(true, false, true, false); gl.lineWidth(1); gl.cullFace(gl.FRONT); gl.stencilFunc(gl.LESS, 3, 255); gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL, true)
  return ['BLEND', 'BLEND_SRC_RGB', 'BLEND_SRC_ALPHA', 'BLEND_DST_RGB', 'BLEND_EQUATION', 'COLOR_CLEAR_VALUE', 'VIEWPORT', 'SCISSOR_BOX', 'DEPTH_FUNC', 'COLOR_WRITEMASK', 'CULL_FACE_MODE', 'STENCIL_FUNC', 'STENCIL_REF', 'STENCIL_BACK_REF', 'STENCIL_VALUE_MASK', 'UNPACK_FLIP_Y_WEBGL', 'CURRENT_PROGRAM'].map((k) => show(gl.getParameter(gl[k]))).concat(gl.isEnabled(gl.BLEND), err()) })
gl.disable(gl.BLEND); gl.colorMask(true, true, true, true)
put('buffer', () => { const b = gl.createBuffer(); const r = [gl.isBuffer(b)]; gl.bindBuffer(gl.ARRAY_BUFFER, b); r.push(gl.isBuffer(b), gl.getParameter(gl.ARRAY_BUFFER_BINDING) === b); gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([1, 2, 3, 4]), gl.STATIC_DRAW); r.push(gl.getBufferParameter(gl.ARRAY_BUFFER, gl.BUFFER_SIZE), gl.getBufferParameter(gl.ARRAY_BUFFER, gl.BUFFER_USAGE))
  gl.bufferSubData(gl.ARRAY_BUFFER, 4, new Float32Array([9])); const back = new Float32Array(4); gl.getBufferSubData(gl.ARRAY_BUFFER, 0, back); r.push([...back]); gl.bufferSubData(gl.ARRAY_BUFFER, 14, new Float32Array([9])); r.push(err()); gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, b); r.push(err()); gl.deleteBuffer(b); r.push(gl.isBuffer(b), gl.getParameter(gl.ARRAY_BUFFER_BINDING)); gl.bufferData(gl.ARRAY_BUFFER, 4, gl.STATIC_DRAW); r.push(err()); return r })
put('attrib', () => { const b = gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, b); gl.bufferData(gl.ARRAY_BUFFER, 64, gl.STATIC_DRAW); gl.enableVertexAttribArray(2); gl.vertexAttribPointer(2, 3, gl.FLOAT, false, 12, 0)
  return [gl.getVertexAttrib(2, gl.VERTEX_ATTRIB_ARRAY_ENABLED), gl.getVertexAttrib(2, gl.VERTEX_ATTRIB_ARRAY_SIZE), gl.getVertexAttrib(2, gl.VERTEX_ATTRIB_ARRAY_STRIDE), gl.getVertexAttrib(2, gl.VERTEX_ATTRIB_ARRAY_BUFFER_BINDING) === b, show(gl.getVertexAttrib(5, gl.CURRENT_VERTEX_ATTRIB)), gl.getVertexAttribOffset(2, gl.VERTEX_ATTRIB_ARRAY_POINTER), gl.vertexAttribPointer(99, 3, gl.FLOAT, false, 0, 0), err(), gl.vertexAttribPointer(1, 5, gl.FLOAT, false, 0, 0), err()] })
put('vertex_array', () => { const a = gl.createVertexArray(); const r = [gl.isVertexArray(a)]; gl.bindVertexArray(a); r.push(gl.isVertexArray(a), gl.getVertexAttrib(2, gl.VERTEX_ATTRIB_ARRAY_ENABLED), gl.getParameter(gl.VERTEX_ARRAY_BINDING) === a); gl.bindVertexArray(null); r.push(gl.getVertexAttrib(2, gl.VERTEX_ATTRIB_ARRAY_ENABLED)); return r })
put('texture', () => { const t = gl.createTexture(); gl.bindTexture(gl.TEXTURE_2D, t); const r = [gl.getTexParameter(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER), gl.getTexParameter(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S)]; gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR); r.push(gl.getTexParameter(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER)); gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, 2, 2, 0, gl.RGBA, gl.UNSIGNED_BYTE, null); r.push(err()); gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, gl.RGBA, gl.UNSIGNED_BYTE, document.createElement('canvas')); r.push(err()); gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, 4, 4, 0, gl.RGBA, gl.UNSIGNED_BYTE, new Uint8Array(4)); r.push(err()); gl.generateMipmap(gl.TEXTURE_2D); r.push(err()); gl.bindTexture(gl.TEXTURE_CUBE_MAP, t); r.push(err()); gl.texParameteri(gl.TEXTURE_2D, 5, 5); r.push(err()); return r })
put('framebuffer', () => { const fb = gl.createFramebuffer(); const r = [gl.checkFramebufferStatus(gl.FRAMEBUFFER)]; gl.bindFramebuffer(gl.FRAMEBUFFER, fb); r.push(gl.checkFramebufferStatus(gl.FRAMEBUFFER)); const t = gl.createTexture(); gl.bindTexture(gl.TEXTURE_2D, t); gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, 4, 4, 0, gl.RGBA, gl.UNSIGNED_BYTE, null); gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, t, 0); r.push(gl.checkFramebufferStatus(gl.FRAMEBUFFER), gl.getFramebufferAttachmentParameter(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.FRAMEBUFFER_ATTACHMENT_OBJECT_TYPE)); const rb = gl.createRenderbuffer(); gl.bindRenderbuffer(gl.RENDERBUFFER, rb); gl.renderbufferStorage(gl.RENDERBUFFER, gl.DEPTH24_STENCIL8, 4, 4); gl.framebufferRenderbuffer(gl.FRAMEBUFFER, gl.DEPTH_STENCIL_ATTACHMENT, gl.RENDERBUFFER, rb); r.push(gl.checkFramebufferStatus(gl.FRAMEBUFFER), gl.getRenderbufferParameter(gl.RENDERBUFFER, gl.RENDERBUFFER_WIDTH), err()); gl.bindFramebuffer(gl.FRAMEBUFFER, null); return r })
put('pixels', () => { gl.viewport(0, 0, 40, 20); gl.clearColor(0.2, 0.4, 0.6, 1); gl.clear(gl.COLOR_BUFFER_BIT); const px = new Uint8Array(8); gl.readPixels(0, 0, 2, 1, gl.RGBA, gl.UNSIGNED_BYTE, px); const c = document.createElement('canvas').getContext('2d'); c.drawImage(canvas, 0, 0); return [[...px], [...c.getImageData(3, 3, 1, 1).data], canvas.toDataURL().length > 100, err()] })
put('scissored', () => { gl.enable(gl.SCISSOR_TEST); gl.scissor(0, 0, 10, 10); gl.clearColor(1, 0, 0, 1); gl.clear(gl.COLOR_BUFFER_BIT); gl.disable(gl.SCISSOR_TEST); const px = new Uint8Array(4), far = new Uint8Array(4); gl.readPixels(5, 5, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, px); gl.readPixels(30, 15, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, far); const c = document.createElement('canvas').getContext('2d'); c.drawImage(canvas, 0, 0); return [[...px], [...far], [...c.getImageData(5, 15, 1, 1).data], [...c.getImageData(5, 5, 1, 1).data]] })
put('sync', () => { const s = gl.fenceSync(gl.SYNC_GPU_COMMANDS_COMPLETE, 0); return [Object.prototype.toString.call(s), gl.isSync(s), gl.getSyncParameter(s, gl.SYNC_STATUS) === gl.UNSIGNALED || gl.getSyncParameter(s, gl.SYNC_STATUS) === gl.SIGNALED, typeof gl.clientWaitSync(s, 0, 0)] })
put('query', () => { const q = gl.createQuery(); gl.beginQuery(gl.ANY_SAMPLES_PASSED, q); const r = [gl.getQuery(gl.ANY_SAMPLES_PASSED, gl.CURRENT_QUERY) === q]; gl.endQuery(gl.ANY_SAMPLES_PASSED); r.push(gl.getQueryParameter(q, gl.QUERY_RESULT_AVAILABLE), err()); return r })
put('extension', () => { const e = gl.getExtension('EXT_texture_filter_anisotropic'); return [e === gl.getExtension('ext_texture_filter_anisotropic'), Object.prototype.toString.call(e), gl.getParameter(e.MAX_TEXTURE_MAX_ANISOTROPY_EXT), gl.getExtension('no'), show(gl.getParameter(gl.COMPRESSED_TEXTURE_FORMATS)), gl.getExtension('WEBGL_compressed_texture_etc1') !== null, show(gl.getParameter(gl.COMPRESSED_TEXTURE_FORMATS))] })
put('renderer', () => { const e = gl.getExtension('WEBGL_debug_renderer_info'); return [gl.getParameter(e.UNMASKED_VENDOR_WEBGL), gl.getParameter(e.UNMASKED_RENDERER_WEBGL)] })
put('arguments', () => gl.bindBuffer(gl.ARRAY_BUFFER))
put('wrong', () => gl.bindBuffer(gl.ARRAY_BUFFER, {}))
put('foreign', () => { const other = document.createElement('canvas').getContext('webgl2'); gl.bindBuffer(gl.ARRAY_BUFFER, other.createBuffer()); return err() })
put('event', () => { const e = new WebGLContextEvent('x', { statusMessage: 'm', cancelable: true }); return [e.type, e.statusMessage, e.cancelable, Object.prototype.toString.call(e), e instanceof Event] })
const events = []
for (const type of ['webglcontextlost', 'webglcontextrestored']) canvas.addEventListener(type, (e) => { events.push([e.type, e.cancelable, e.constructor.name, e.statusMessage, gl.isContextLost()]); e.preventDefault() })
const lose = gl.getExtension('WEBGL_lose_context')
lose.loseContext()
out.lost = [gl.isContextLost(), events.length, err(), err(), gl.getParameter(gl.VERSION), show(gl.createBuffer()), gl.getContextAttributes(), gl.getSupportedExtensions(), gl.getExtension('EXT_float_blend'), gl.checkFramebufferStatus(gl.FRAMEBUFFER)]
await new Promise((r) => setTimeout(r, 50))
lose.restoreContext()
await new Promise((r) => setTimeout(r, 100))
out.events = events
out.restored = [gl.isContextLost(), gl.getParameter(gl.CURRENT_PROGRAM), gl.isProgram(p), show(gl.getParameter(gl.VERSION))]
return out
})()
