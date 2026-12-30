/** assert.deepEqual and deepStrictEqual, util.isDeepStrictEqual. */
export function deepEqual(a: any, b: any, strict: boolean, seen?: Map<any, any>): boolean {
  if (a === b) return a !== 0 || !strict || Object.is(a, b);
  if (strict) {
    if (typeof a !== 'object') return typeof a === 'number' && Number.isNaN(a) && Number.isNaN(b);
    if (typeof b !== 'object' || a === null || b === null) return false;
    if (Object.getPrototypeOf(a) !== Object.getPrototypeOf(b)) return false;
  } else {
    if (a === null || typeof a !== 'object') return (b === null || typeof b !== 'object') && (a == b || (a !== a && b !== b));
    if (b === null || typeof b !== 'object') return false;
  }
  const tag = Object.prototype.toString.call(a);
  if (tag !== Object.prototype.toString.call(b)) return false;
  if (Array.isArray(a) !== Array.isArray(b)) return false;
  if (a instanceof Date && b instanceof Date) { if (a.getTime() !== b.getTime() && !(Number.isNaN(a.getTime()) && Number.isNaN(b.getTime()))) return false; }
  else if (a instanceof RegExp) { if (String(a) !== String(b) || a.lastIndex !== b.lastIndex) return false; }
  else if (a instanceof Error) { if (a.message !== b.message || a.name !== b.name || !deepEqual((a as any).cause, b.cause, strict, seen)) return false; }
  else if (ArrayBuffer.isView(a)) {
    const x = a as any, y = b as any;
    if (x.length !== y.length || x.byteLength !== y.byteLength) return false;
    for (let i = 0; i < x.length; i++) if (!Object.is(x[i], y[i]) && (strict || x[i] != y[i])) return false;
    return true;
  } else if (tag === '[object Number]' || tag === '[object String]' || tag === '[object Boolean]' || tag === '[object BigInt]') { if (!Object.is(a.valueOf(), b.valueOf())) return false; }
  seen ??= new Map();
  if (seen.get(a) === b) return true;
  seen.set(a, b);
  try {
    if (Array.isArray(a) && a.length !== b.length) return false;
    const keys = Object.keys(a), others = Object.keys(b);
    if (keys.length !== others.length) return false;
    for (const key of keys) if (!Object.hasOwn(b, key)) return false;
    if (strict) {
      const enumerable = (o: any) => Object.getOwnPropertySymbols(o).filter(s => Object.prototype.propertyIsEnumerable.call(o, s));
      const symbols = enumerable(a);
      if (symbols.length !== enumerable(b).length) return false;
      for (const s of symbols) if (!Object.hasOwn(b, s) || !deepEqual(a[s], b[s], strict, seen)) return false;
    }
    if (a instanceof Set) {
      if (a.size !== b.size) return false;
      const rest = [...b].filter(v => !a.has(v));
      for (const value of a) {
        if (b.has(value)) continue;
        const at = rest.findIndex(other => deepEqual(value, other, strict, seen));
        if (at < 0) return false;
        rest.splice(at, 1);
      }
    } else if (a instanceof Map) {
      if (a.size !== b.size) return false;
      for (const [key, value] of a) {
        if (b.has(key)) { if (!deepEqual(value, b.get(key), strict, seen)) return false; continue; }
        if (![...b].some(([k, v]: any) => deepEqual(key, k, strict, seen) && deepEqual(value, v, strict, seen))) return false;
      }
    }
    for (const key of keys) if (!deepEqual(a[key], b[key], strict, seen)) return false;
    return true;
  } finally {
    seen.delete(a);
  }
}
