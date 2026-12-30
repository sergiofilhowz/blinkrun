// How exactly a context keeps its matrix: what is given to it as single precision, and what is not.
(() => {
const c = document.createElement('canvas').getContext('2d')
const m = () => { const t = c.getTransform(); return [t.a, t.b, t.c, t.d, t.e, t.f].map(String) }
const out = {}
const look = (name, f) => { c.reset(); f(); out[name] = m() }
look('transform', () => c.transform(1.1, 0.1, 0.2, 1.3, 893.88, 0.7))
look('transform_twice', () => { c.transform(1.5, 0, 0, -1.5, 0, 893.88); c.transform(0.24, 0, 0, -0.24, 0, 595.92) })
look('set', () => c.setTransform(1.1, 0.1, 0.2, 1.3, 893.88, 0.7))
look('set_matrix', () => c.setTransform(new DOMMatrix([1.1, 0.1, 0.2, 1.3, 893.88, 0.7])))
look('set_dictionary', () => c.setTransform({ a: 1.1, e: 893.88 }))
look('scale', () => c.scale(1.1, 0.3))
look('scale_twice', () => { c.scale(1.1, 0.3); c.scale(1.7, 0.9) })
look('translate', () => c.translate(893.88, 0.7))
look('translate_scaled', () => { c.scale(1.1, 0.3); c.translate(893.88, 0.7) })
look('rotate', () => c.rotate(0.3))
look('rotate_moved', () => { c.translate(10.1, 7.3); c.rotate(0.3); c.scale(0.7, 0.7) })
look('huge', () => c.transform(1e300, 0, 0, 1, 0, 0))
look('huge_scale', () => c.scale(1e300, 1))
look('huge_translate', () => c.translate(1e300, 1))
look('huge_set', () => c.setTransform(1e300, 0, 0, 1, 0, 0))
look('set_twice', () => { c.setTransform(1.1, 0, 0, 1.1, 0.1, 0.1); c.transform(1.1, 0, 0, 1.1, 0.1, 0.1) })
return out
})()
