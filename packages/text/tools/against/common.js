// What every generator of this directory can use. A generator calls `emit(kind, …inputs, expected)` for each case;
// `random` is seeded, so a seed always makes the same cases.
let state = BigInt.asUintN(64, (BigInt(SEED) ** 5n + 0x1234567n) * 0xD6E8FEB86659FD93n)
const next = () => { // splitmix64
  state = BigInt.asUintN(64, state + 0x9E3779B97F4A7C15n)
  let z = state
  z = BigInt.asUintN(64, (z ^ (z >> 30n)) * 0xBF58476D1CE4E5B9n)
  z = BigInt.asUintN(64, (z ^ (z >> 27n)) * 0x94D049BB133111EBn)
  return z ^ (z >> 31n)
}
const random = (n) => Number(next() % BigInt(n))
const pick = (list) => list[random(list.length)]
const chance = (percent) => random(100) < percent
const escaped = (value) => String(value).replace(/[^\x20-\x5B\x5D-\x7E]/g, (c) => '\\u' + c.charCodeAt(0).toString(16).padStart(4, '0'))
const lines = []
const emit = (...fields) => { lines.push(fields.map(escaped).join('\t')) }
const attempt = (f) => { try { return f() } catch (e) { return `${e.name}: ${e.message}` } }
const allLocales = 'de de-AT de-BE de-CH de-IT de-LI de-LU en en-001 en-150 en-AE en-AG en-AI en-AS en-AT en-AU en-BB en-BE en-BI en-BM en-BS en-BW en-BZ en-CA en-CC en-CH en-CK en-CM en-CX en-CY en-CZ en-DE en-DG en-DK en-DM en-ER en-ES en-FI en-FJ en-FK en-FM en-FR en-GB en-GD en-GG en-GH en-GI en-GM en-GS en-GU en-GY en-HK en-HU en-ID en-IE en-IL en-IM en-IN en-IO en-IT en-JE en-JM en-KE en-KI en-KN en-KY en-LC en-LR en-LS en-MG en-MH en-MO en-MP en-MS en-MT en-MU en-MV en-MW en-MY en-NA en-NF en-NG en-NL en-NO en-NR en-NU en-NZ en-PG en-PH en-PK en-PL en-PN en-PR en-PT en-PW en-RO en-RW en-SB en-SC en-SD en-SE en-SG en-SH en-SI en-SK en-SL en-SS en-SX en-SZ en-TC en-TK en-TO en-TT en-TV en-TZ en-UG en-UM en-VC en-VG en-VI en-VU en-WS en-ZA en-ZM en-ZW es es-419 es-AR es-BO es-BR es-BZ es-CL es-CO es-CR es-CU es-DO es-EA es-EC es-GQ es-GT es-HN es-IC es-MX es-NI es-PA es-PE es-PH es-PR es-PY es-SV es-US es-UY es-VE pt pt-AO pt-CH pt-CV pt-GQ pt-GW pt-LU pt-MO pt-MZ pt-PT pt-ST pt-TL'.split(' ')
