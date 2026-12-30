// Numbers of every size and shape, to text and back.
const buffer = new DataView(new ArrayBuffer(8))
const anyDouble = () => { buffer.setUint32(0, random(2 ** 32)); buffer.setUint32(4, random(2 ** 32)); return buffer.getFloat64(0) }
const bits = (x) => { buffer.setFloat64(0, x); return Number.isNaN(x) ? 'nan' : buffer.getBigUint64(0).toString(16).padStart(16, '0') }
const some = () => {
  const k = random(20)
  if (k < 4) return anyDouble()
  if (k < 7) return random(1e6) / pick([1, 2, 4, 8, 10, 100, 1000, 3, 7])
  if (k < 9) return (random(2 ** 32) + random(1000) / pick([8, 16, 1000])) * pick([1, 1e3, 1e6, 1e12])
  if (k < 11) return (random(1000) + 0.5) / pick([1, 10, 100, 1000, 1e6])
  if (k < 12) return pick([0, -0, NaN, Infinity, -Infinity, 1e21, 1e-7, 123456789012345680000, 5e-324, 1.7976931348623157e308, 0.000001, 1e-6, 999999.5, 0.5, 1.5, 2.5, 25, 35, 1e23, 9.999999999999999e22])
  if (k < 14) return -random(1e9) / pick([1, 2, 4, 1024, 1e5])
  if (k < 16) return Math.round(anyDouble() % 1e15) / pick([1, 32, 1e4])
  if (k < 18) return (1 + random(99)) * 10 ** (random(60) - 30)
  return Number(BigInt(1 + random(2 ** 31)) << BigInt(random(900)))
}
const show = (x) => bits(x)
for (let i = 0; i < 20000; i++) {
  const x = some(), places = chance(70) ? random(8) : random(101), radix = 2 + random(35)
  emit('number', show(x), places, radix, String(x), x.toFixed(places), x.toExponential(places), x.toExponential(), x.toPrecision(places + 1 > 100 ? 100 : places + 1), x.toString(radix))
}
const D = () => { let s = ''; for (let i = random(chance(10) ? 60 : 12); i >= 0; i--) s += random(10); return s }
const SP = [' ', '\n', '\t', '\u00a0', '\ufeff', '\u2003', '\u180e', '\u2028', '\x85', '\v']
const texts = () => {
  let s = pick(['', '', '', '-', '+', '--'])
  const k = random(24)
  if (k < 5) s += D()
  else if (k < 9) s += D() + '.' + D()
  else if (k < 10) s += '.' + D()
  else if (k < 11) s += D() + '.'
  else if (k < 14) s += D() + (chance(50) ? '.' + D() : '') + pick(['e', 'E']) + pick(['', '+', '-']) + (chance(90) ? random(pick([10, 30, 330, 400])) : '')
  else if (k < 15) s += pick(['Infinity', 'infinity', 'Infinit', 'Infinityx', 'NaN', '', '.', 'e5', '.e1', '1_000', '0b', '0x', '0o8', '1e1000', '1e-1000'])
  else if (k < 17) s += pick(['0x', '0X']) + Array.from({ length: 1 + random(chance(10) ? 300 : 24) }, () => pick([...'0123456789abcdefABCDEF'])).join('')
  else if (k < 18) s += pick(['0b', '0B']) + Array.from({ length: 1 + random(80) }, () => random(2)).join('')
  else if (k < 19) s += pick(['0o', '0O']) + Array.from({ length: 1 + random(30) }, () => random(8)).join('')
  else if (k < 21) s += Array.from({ length: 1 + random(30) }, () => pick([...'0123456789abcdefghijklmnopqrstuvwxyzXYZ'])).join('')
  else if (k < 23) s += (BigInt(random(2 ** 32)) * 2097152n + 1n + 9007199254740992n * BigInt(random(5))).toString() + pick(['', '.5', '.50000000000000000000000001', '000'])
  else s += '9007199254740993' + pick(['', '.0', '.0000000000000000000000000000000001', '0'.repeat(random(30))])
  if (chance(15)) s += pick(['x', 'px', '%', ' 1', 'n', '_', '.', '.5', 'e', 'é'])
  if (chance(20)) s = pick(SP) + s
  if (chance(20)) s += pick(SP)
  return s
}
for (let i = 0; i < 20000; i++) {
  const s = texts(), radix = pick([0, 0, 10, 16, 2, 8, 36, 32, 4, 3, 7, 1, 37, -1, 5, 12, 20, 29])
  emit('read_number', s, radix, show(Number(s)), show(parseFloat(s)), show(parseInt(s, radix)))
}
