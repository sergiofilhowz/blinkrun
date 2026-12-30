// Whole numbers of many sizes through every operation.
const big = () => {
  const words = pick([0, 1, 1, 1, 2, 2, 3, 4, 7, 20])
  let x = 0n
  for (let i = 0; i < words; i++) x = (x << 32n) | BigInt(pick([0, 1, 2 ** 32 - 1, 2 ** 31, random(2 ** 32), random(2 ** 32), random(2 ** 32), random(100)]))
  return chance(50) ? -x : x
}
const buffer = new DataView(new ArrayBuffer(8))
const bits = (x) => { buffer.setFloat64(0, x); return Number.isNaN(x) ? 'nan' : buffer.getBigUint64(0).toString(16).padStart(16, '0') }
const order = (a, b) => a < b ? -1 : a > b ? 1 : a == b ? 0 : 'none'
for (let i = 0; i < 20000; i++) {
  const a = big(), b = chance(10) ? a + BigInt(random(3) - 1) : big(), radix = 2 + random(35), n = random(chance(80) ? 70 : 700)
  emit('bigint', a, b, a + b, a - b, a * b, b ? a / b : 'none', b ? a % b : 'none', a & b, a | b, a ^ b, ~a, order(a, b))
  emit('bigint_bits', a, n, a << BigInt(n), a >> BigInt(n), BigInt.asIntN(n, a), BigInt.asUintN(n, a), BigInt.asUintN(64, a), a.toString(radix), radix)
  const k = random(9)
  const f = k < 3 ? Number(b) : k < 5 ? Number(a) : k < 6 ? Number(a) + 0.5 : k < 7 ? random(1e6) / 4 : pick([NaN, Infinity, -Infinity, 0, -0.5, 0.5, 1e300])
  emit('bigint_float', a, bits(f), bits(Number(a)), order(a, f), attempt(() => String(BigInt(f))).replace(/^RangeError.*/, 'none'))
  const small = BigInt(random(2000) - 1000), e = BigInt(random(40))
  emit('bigint_power', small, e, small ** e)
}
for (let i = 0; i < 5000; i++) {
  let s = big().toString()
  if (chance(40)) { const r = pick([2, 8, 16]); s = pick({ 2: ['0b', '0B'], 8: ['0o', '0O'], 16: ['0x', '0X'] }[r]) + (big() ** 2n).toString(r) }
  if (chance(10)) s = pick(['', ' ', '-', '+', '+5', '-0', '0x', '1n', '1.0', '1e3', '-0x1', '007', '0b2', '1_0', 'x', '- 1'])
  if (chance(20)) s = pick([' ', '\n', '\u00a0', '\ufeff']) + s
  if (chance(20)) s += pick([' ', '\n', '\u2029', 'n'])
  emit('read_bigint', s, attempt(() => String(BigInt(s))).replace(/^SyntaxError.*/s, 'none'))
}
