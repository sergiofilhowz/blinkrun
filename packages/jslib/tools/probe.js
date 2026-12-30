// Runs one probe: what a line of script gives or throws, as text. Chromium and the engine both run this file.
globalThis.probe = (line) => {
  const show = (v, depth = 0) => {
    if (typeof v === 'string') return JSON.stringify(v)
    if (typeof v === 'bigint') return v + 'n'
    if (Object.is(v, -0)) return '-0'
    if (typeof v === 'symbol' || v === null || typeof v !== 'object' && typeof v !== 'function') return String(v)
    if (typeof v === 'function') return `[Function ${v.name}]`
    if (v instanceof Error) return `[${v.name}: ${v.message}]`
    if (depth > 4) return '…'
    if (Array.isArray(v)) { const out = []; for (let i = 0; i < v.length; i++) out.push(i in v ? show(v[i], depth + 1) : '<hole>'); return `[${out.join(', ')}]` }
    if (v instanceof Date) return `Date(${+v})`
    if (v instanceof RegExp) return String(v)
    if (v instanceof Map) return `Map{${[...v].map(([k, x]) => show(k, depth + 1) + ' => ' + show(x, depth + 1)).join(', ')}}`
    if (v instanceof Set) return `Set{${[...v].map((x) => show(x, depth + 1)).join(', ')}}`
    if (ArrayBuffer.isView(v) && !(v instanceof DataView)) return `${v[Symbol.toStringTag]}[${Array.from(v, (x) => show(x)).join(', ')}]`
    const tag = Object.prototype.toString.call(v).slice(8, -1)
    return (tag === 'Object' ? '' : tag) + `{${Reflect.ownKeys(v).map((k) => `${String(k)}: ${show(v[k], depth + 1)}`).join(', ')}}`
  }
  try { return show((0, eval)(line)) } catch (e) { return e instanceof Error ? `throws ${e.name}: ${e.message}` : `throws ${show(e)}` }
}
