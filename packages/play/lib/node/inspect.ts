// util.inspect and util.format, with Node's layout.

const N = globalThis.__blinkrun;
export const custom = Symbol.for('nodejs.util.inspect.custom');

export const colorCodes: Record<string, [number, number]> = {
  reset: [0, 0], bold: [1, 22], dim: [2, 22], italic: [3, 23], underline: [4, 24], blink: [5, 25], inverse: [7, 27], hidden: [8, 28], strikethrough: [9, 29], doubleunderline: [21, 24], overlined: [53, 55],
  black: [30, 39], red: [31, 39], green: [32, 39], yellow: [33, 39], blue: [34, 39], magenta: [35, 39], cyan: [36, 39], white: [37, 39],
  gray: [90, 39], grey: [90, 39], blackBright: [90, 39], redBright: [91, 39], greenBright: [92, 39], yellowBright: [93, 39], blueBright: [94, 39], magentaBright: [95, 39], cyanBright: [96, 39], whiteBright: [97, 39],
  bgBlack: [40, 49], bgRed: [41, 49], bgGreen: [42, 49], bgYellow: [43, 49], bgBlue: [44, 49], bgMagenta: [45, 49], bgCyan: [46, 49], bgWhite: [47, 49], bgGray: [100, 49],
};
const styles: Record<string, string> = { special: 'cyan', number: 'yellow', bigint: 'yellow', boolean: 'yellow', undefined: 'grey', null: 'bold', string: 'green', symbol: 'green', date: 'magenta', regexp: 'red', module: 'underline' };

const defaults = { showHidden: false, depth: 2, colors: false, customInspect: true, showProxy: false, maxArrayLength: 100, maxStringLength: 10000, breakLength: 128, compact: 3, sorted: false, getters: false, numericSeparator: false };

export function inspect(value: any, options?: any, depth?: any, colors?: any): string {
  const context: any = { ...defaults, breakLength: 80, budget: {}, indentation: 0, seen: [], currentDepth: 0, circular: undefined };
  if (typeof options === 'boolean') { context.showHidden = options; if (depth !== undefined) context.depth = depth; if (colors !== undefined) context.colors = colors; }
  else if (options) for (const key of Object.keys(options)) if (key in defaults || key === 'stylize') context[key] = options[key];
  context.stylize = context.colors ? stylizeWithColor : (text: string) => text;
  context.maxArrayLength ??= Infinity;
  context.maxStringLength ??= Infinity;
  return formatValue(context, value, 0, true);
}
Object.assign(inspect, { custom, defaultOptions: defaults, colors: colorCodes, styles });

function stylizeWithColor(text: string, style: string) {
  const code = colorCodes[styles[style]];
  return code ? `\u001b[${code[0]}m${text}\u001b[${code[1]}m` : text;
}

const escapes: Record<string, string> = { '\n': '\\n', '\r': '\\r', '\t': '\\t', '\b': '\\b', '\f': '\\f', '\v': '\\v', '\\': '\\\\' };
export function quote(text: string): string {
  const mark = !text.includes("'") ? "'" : !text.includes('"') ? '"' : !text.includes('`') && !text.includes('${') ? '`' : "'";
  return mark + text.replace(/[\u0000-\u001f\u007f-\u009f\\]|['"`]|[\ud800-\udbff](?![\udc00-\udfff])|(?<![\ud800-\udbff])[\udc00-\udfff]/g, c =>
    c === "'" || c === '"' || c === '`' ? (c === mark ? '\\' + c : c) : escapes[c] ?? (c > '\ud7ff' ? '\\u' + c.charCodeAt(0).toString(16).toUpperCase() : '\\x' + c.charCodeAt(0).toString(16).toUpperCase().padStart(2, '0'))) + mark;
}

function formatPrimitive(context: any, value: any): string {
  const style = context.stylize;
  switch (typeof value) {
    case 'string': {
      let trailer = '';
      if (value.length > context.maxStringLength) {
        const rest = value.length - context.maxStringLength;
        value = value.slice(0, context.maxStringLength);
        trailer = `... ${rest} more character${rest > 1 ? 's' : ''}`;
      }
      if (context.compact !== true && value.length > 16 && value.length > context.breakLength - context.indentation - 4)
        return value.split(/(?<=\n)/).map((line: string) => style(quote(line), 'string')).join(` +\n${' '.repeat(context.indentation + 2)}`) + trailer;
      return style(quote(value), 'string') + trailer;
    }
    case 'number': return style(Object.is(value, -0) ? '-0' : `${value}`, 'number');
    case 'bigint': return style(`${value}n`, 'bigint');
    case 'boolean': return style(`${value}`, 'boolean');
    case 'undefined': return style('undefined', 'undefined');
    case 'symbol': return style(String(value), 'symbol');
  }
  return style('null', 'null');
}

function constructorName(value: any, tag: string): string | null {
  let object = value;
  while (object) {
    const own = Object.getOwnPropertyDescriptor(object, 'constructor');
    if (own && typeof own.value === 'function' && own.value.name !== '' && value instanceof own.value) return String(own.value.name);
    object = Object.getPrototypeOf(object);
  }
  void tag;
  return null;
}
const prefix = (name: string | null, tag: string, fallback: string, size = '') => {
  if (name === null) return tag !== '' && fallback !== tag ? `[${fallback}${size}: null prototype] [${tag}] ` : `[${fallback}${size}: null prototype] `;
  return tag !== '' && name !== tag ? `${name}${size} [${tag}] ` : `${name}${size} `;
};

function formatValue(context: any, value: any, recurse: number, typed = false): string {
  if ((typeof value !== 'object' && typeof value !== 'function') || value === null) return formatPrimitive(context, value);
  const proxy = N.proxyDetails(value);
  if (proxy) {
    if (context.showProxy) return `Proxy [ ${formatValue(context, proxy[0], recurse)}, ${formatValue(context, proxy[1], recurse)} ]`;
    value = proxy[0];
    if (N.proxyDetails(value)) return formatValue(context, value, recurse);
  }
  if (context.customInspect) {
    const own = value[custom];
    if (typeof own === 'function' && own !== inspect && !(value.constructor && value.constructor.prototype === value)) {
      const depth = context.depth === null ? null : context.depth - recurse;
      const { budget: _b, seen: _s, indentation: _i, currentDepth: _c, circular: _r, ...plain } = context;
      const result = own.call(value, depth, { ...plain, depth, stylize: context.stylize }, inspect);
      if (result !== value) return typeof result === 'object' ? formatValue(context, result, recurse) : String(result).replaceAll('\n', `\n${' '.repeat(context.indentation)}`);
    }
  }
  if (context.seen.includes(value)) {
    context.circular ??= new Map();
    let index = context.circular.get(value);
    if (index === undefined) context.circular.set(value, (index = context.circular.size + 1));
    return context.stylize(`[Circular *${index}]`, 'special');
  }
  return formatObject(context, value, recurse, typed);
}

function ownKeys(value: any, hidden: boolean): any[] {
  if (hidden) return Reflect.ownKeys(value).filter(k => typeof k === 'symbol' || true);
  const symbols = Object.getOwnPropertySymbols(value).filter(s => Object.prototype.propertyIsEnumerable.call(value, s));
  const keys: any[] = Object.keys(value);
  return symbols.length ? [...keys, ...symbols] : keys;
}
const isIndex = (key: any) => typeof key === 'string' && /^(0|[1-9]\d{0,9})$/.test(key) && +key < 4294967295;

function formatObject(context: any, value: any, recurse: number, typed: boolean): string {
  let tag = '';
  try { const own = value[Symbol.toStringTag]; if (typeof own === 'string' && own !== '') tag = own; } catch {}
  const name = constructorName(value, tag);
  const className = Object.prototype.toString.call(value);
  let keys: any[] = [], base = '', braces = ['{', '}'], list = false;
  let entries: () => string[] = () => [];
  const many = (count: number) => (count > 1 ? 's' : '');

  if (Array.isArray(value)) {
    const start = name !== 'Array' || tag !== '' ? prefix(name, tag, 'Array', `(${value.length})`) : '';
    keys = ownKeys(value, context.showHidden).filter(k => !isIndex(k) && !(k === 'length' && !context.showHidden));
    braces = [`${start}[`, ']'];
    if (value.length === 0 && keys.length === 0) return `${braces[0]}]`;
    list = true;
    entries = () => {
      const out: string[] = [], max = Math.min(Math.max(0, context.maxArrayLength), value.length);
      let i = 0;
      for (; i < value.length && out.length < max; i++) {
        if (!Object.hasOwn(value, i)) {
          let end = i;
          while (end < value.length && !Object.hasOwn(value, end)) end++;
          out.push(context.stylize(`<${end - i} empty item${many(end - i)}>`, 'undefined'));
          i = end - 1;
        } else out.push(formatProperty(context, value, recurse, i, 1));
      }
      if (i < value.length) out.push(`... ${value.length - i} more item${many(value.length - i)}`);
      return out;
    };
  } else if (value instanceof Set || className === '[object Set]') {
    keys = ownKeys(value, context.showHidden);
    const start = name !== 'Set' || tag !== 'Set' ? prefix(name, tag, 'Set', `(${value.size})`) : `Set(${value.size}) `;
    if (value.size === 0 && keys.length === 0) return `${start}{}`;
    braces = [`${start}{`, '}'];
    entries = () => { context.indentation += 2; const out = Array.from(value as any, (v: any) => formatValue(context, v, recurse)); context.indentation -= 2; return limit(out); };
  } else if (value instanceof Map || className === '[object Map]') {
    keys = ownKeys(value, context.showHidden);
    const start = name !== 'Map' || tag !== 'Map' ? prefix(name, tag, 'Map', `(${value.size})`) : `Map(${value.size}) `;
    if (value.size === 0 && keys.length === 0) return `${start}{}`;
    braces = [`${start}{`, '}'];
    entries = () => { context.indentation += 2; const out = Array.from(value as any, ([k, v]: any) => `${formatValue(context, k, recurse)} => ${formatValue(context, v, recurse)}`); context.indentation -= 2; return limit(out); };
  } else if (ArrayBuffer.isView(value) && className !== '[object DataView]') {
    const array = value as any;
    keys = ownKeys(value, context.showHidden).filter(k => !isIndex(k));
    braces = [`${prefix(name, tag, tag, `(${array.length})`)}[`, ']'];
    if (array.length === 0 && keys.length === 0) return `${braces[0]}]`;
    list = true;
    entries = () => {
      const max = Math.min(Math.max(0, context.maxArrayLength), array.length), out: string[] = [];
      for (let i = 0; i < max; i++) out.push(formatPrimitive(context, array[i]));
      if (array.length > max) out.push(`... ${array.length - max} more item${many(array.length - max)}`);
      return out;
    };
  } else {
    keys = ownKeys(value, context.showHidden);
    if (className === '[object Arguments]') {
      braces = ['[Arguments] [', ']'];
      list = true;
      keys = keys.filter(k => !isIndex(k));
      entries = () => Array.from(value as any, (v: any) => formatValue(context, v, recurse));
    } else if (typeof value === 'function') {
      base = functionBase(value, name, tag);
      if (keys.length === 0) return context.stylize(base, 'special');
    } else if (value instanceof RegExp || className === '[object RegExp]') {
      base = RegExp.prototype.toString.call(value);
      const start = prefix(name, tag, 'RegExp');
      if (start !== 'RegExp ') base = start + base;
      if (keys.length === 0) return context.stylize(base, 'regexp');
    } else if (value instanceof Date || className === '[object Date]') {
      base = Number.isNaN(Date.prototype.getTime.call(value)) ? 'Invalid Date' : Date.prototype.toISOString.call(value);
      const start = prefix(name, tag, 'Date');
      if (start !== 'Date ') base = start + base;
      if (keys.length === 0) return context.stylize(base, 'date');
    } else if (value instanceof Error || className === '[object Error]') {
      base = errorBase(context, value, name, keys);
      if (keys.length === 0) return base;
    } else if (className === '[object ArrayBuffer]' || className === '[object SharedArrayBuffer]') {
      if (typed && keys.length === 0) {}
      braces[0] = `${prefix(name, tag, 'ArrayBuffer')}{`;
      entries = () => {
        const hex = N.text.decode(new Uint8Array(value, 0, Math.min(50, value.byteLength)), 'hex').replace(/(.{2})/g, '$1 ').trim();
        return [`[${context.stylize('Uint8Contents', 'special')}]: <${hex}${value.byteLength > 50 ? ` ... ${value.byteLength - 50} more bytes` : ''}>`, `[byteLength]: ${formatPrimitive(context, value.byteLength)}`];
      };
    } else if (className === '[object Promise]') {
      braces[0] = `${prefix(name, tag, 'Promise')}{`;
      entries = () => {
        const [state, result] = N.promiseState(value);
        if (state === 'pending') return [context.stylize('<pending>', 'special')];
        context.indentation += 2;
        const text = formatValue(context, result, recurse);
        context.indentation -= 2;
        return [state === 'rejected' ? `${context.stylize('<rejected>', 'special')} ${text}` : text];
      };
    } else if (className === '[object WeakSet]' || className === '[object WeakMap]') {
      braces[0] = `${prefix(name, tag, className.slice(8, -1))}{`;
      entries = () => [context.stylize('<items unknown>', 'special')];
    } else if (className === '[object Module]') {
      braces[0] = `[Module: null prototype] {`;
    } else if (/^\[object (Number|String|Boolean|BigInt|Symbol)\]$/.test(className) && typeof value.valueOf() !== 'object') {
      const kind = className.slice(8, -1), inner = value.valueOf();
      if (kind === 'String') keys = keys.filter(k => !isIndex(k));
      base = `[${kind}${name !== kind ? (name === null ? ' (null prototype)' : ` (${name})`) : ''}: ${formatPrimitive({ ...context, stylize: (t: string) => t }, inner)}]`;
      if (tag !== '' && tag !== name) base += ` [${tag}]`;
      if (keys.length === 0) return context.stylize(base, kind.toLowerCase());
    } else {
      const start = name === 'Object' && tag === '' ? '' : prefix(name, tag, 'Object');
      if (keys.length === 0) return `${start}{}`;
      braces[0] = `${start}{`;
    }
  }
  if (recurse > context.depth && context.depth !== null) return context.stylize(`[${Array.isArray(value) ? 'Array' : (prefix(name, tag, 'Object').slice(0, -1) || 'Object')}]`, 'special');

  recurse++;
  context.seen.push(value);
  context.currentDepth = recurse;
  const indentation = context.indentation;
  let output: string[];
  try {
    output = entries();
    for (const key of keys) output.push(formatProperty(context, value, recurse, key, list ? 2 : 0));
  } finally {
    context.indentation = indentation;
  }
  const index = context.circular?.get(value);
  if (index !== undefined) {
    const mark = context.stylize(`<ref *${index}>`, 'special');
    if (context.compact !== true) base = base === '' ? mark : `${mark} ${base}`;
    else braces[0] = `${mark} ${braces[0]}`;
  }
  context.seen.pop();
  if (context.sorted) output = context.sorted === true ? output.sort() : output.sort(context.sorted);
  return reduce(context, output, base, braces, list, recurse, value);

  function limit(out: string[]) {
    const max = context.maxArrayLength;
    if (out.length <= max) return out;
    const rest = out.length - max;
    return [...out.slice(0, max), `... ${rest} more item${many(rest)}`];
  }
}

function functionBase(value: any, name: string | null, tag: string): string {
  const source = Function.prototype.toString.call(value);
  if (source.startsWith('class') && source.endsWith('}')) {
    const own = Object.hasOwn(value, 'name') && value.name !== '' ? value.name : '';
    const parent = Object.getPrototypeOf(value)?.name;
    return `[class ${own || '(anonymous)'}${name !== 'Function' && name !== null ? ` [${name}]` : ''}${parent ? ` extends ${parent}` : name === null ? ' extends null' : ''}]`;
  }
  const kind = /^async\s*(function\s*\*|\*)/.test(source) ? 'AsyncGeneratorFunction' : /^(function\s*\*|\*)/.test(source) ? 'GeneratorFunction' : /^async\b/.test(source) ? 'AsyncFunction' : 'Function';
  let base = `[${kind}${name === null ? ' (null prototype)' : ''}${value.name === '' ? ' (anonymous)' : `: ${value.name}`}]`;
  if (tag !== '' && name !== tag && tag !== kind) base += ` [${tag}]`;
  return base;
}

function errorBase(context: any, error: any, name: string | null, keys: any[]): string {
  let stack = typeof error.stack === 'string' && error.stack ? error.stack : `[${Error.prototype.toString.call(error)}]`;
  for (const key of ['name', 'message', 'stack']) {
    const at = keys.indexOf(key);
    if (at !== -1 && (typeof error[key] !== 'string' || stack.includes(error[key]))) keys.splice(at, 1);
  }
  if ('cause' in error && !keys.includes('cause') && Object.hasOwn(error, 'cause')) keys.push('cause');
  if (Array.isArray(error.errors) && Object.hasOwn(error, 'errors') && !keys.includes('errors')) keys.push('errors');
  // A subclass that kept the name of its parent is shown with its own.
  if (name && typeof error.name === 'string' && error.name === 'Error' && name !== 'Error' && stack.startsWith('Error') && !stack.includes(name)) stack = name + stack.slice(5);
  const frames = stack.indexOf('\n    at');
  if (frames === -1 && !stack.startsWith('[')) stack = `[${stack}]`;
  if (context.indentation !== 0) stack = stack.replaceAll('\n', `\n${' '.repeat(context.indentation)}`);
  return stack;
}

function formatProperty(context: any, value: any, recurse: number, key: any, type: 0 | 1 | 2): string {
  const own = Object.getOwnPropertyDescriptor(value, key) ?? { value: value[key], enumerable: true } as any;
  let text: string, extra = ' ';
  if (own.value !== undefined || !(own.get || own.set)) {
    const more = context.compact !== true || type !== 0 ? 2 : 3;
    context.indentation += more;
    text = formatValue(context, own.value, recurse);
    if (more === 3 && context.breakLength < text.length) extra = `\n${' '.repeat(context.indentation)}`;
    context.indentation -= more;
  } else if (own.get) {
    text = context.stylize(own.set ? '[Getter/Setter]' : '[Getter]', 'special');
    if (context.getters) { try { text = `${context.stylize('[Getter:', 'special')} ${formatValue(context, value[key], recurse)}${context.stylize(']', 'special')}`; } catch {} }
  } else text = context.stylize('[Setter]', 'special');
  if (type === 1) return text;
  let name: string;
  if (typeof key === 'symbol') name = context.stylize(String(key), 'symbol');
  else if (key === '__proto__') name = "['__proto__']";
  else if (!own.enumerable) name = `[${key}]`;
  else name = /^[a-zA-Z_][a-zA-Z_0-9]*$/.test(key) ? key : context.stylize(quote(key), 'string');
  return `${name}:${extra}${text}`;
}

const visible = (text: string) => text.replace(/\u001b\[\d\d?m/g, '');

function group(context: any, output: string[], value: any): string[] {
  let total = 0, longest = 0, length = output.length;
  if (value !== undefined && context.maxArrayLength < value.length) length--; // the "more items" line
  const lengths: number[] = [];
  for (let i = 0; i < length; i++) {
    const n = context.colors ? visible(output[i]).length : output[i].length;
    lengths.push(n);
    total += n + 2;
    if (longest < n) longest = n;
  }
  const actual = longest + 2;
  if (actual * 3 + context.indentation < context.breakLength && (total / actual > 5 || longest <= 6)) {
    const bias = Math.sqrt(actual - total / output.length), biased = Math.max(actual - 3 - bias, 1);
    const columns = Math.min(Math.round(Math.sqrt(2.5 * biased * length) / biased), Math.floor((context.breakLength - context.indentation) / actual), context.compact * 4, 15);
    if (columns <= 1) return output;
    const widths: number[] = [], rows: string[] = [];
    for (let i = 0; i < columns; i++) {
      let width = 0;
      for (let j = i; j < length; j += columns) if (lengths[j] > width) width = lengths[j];
      widths.push(width + 2);
    }
    const start = value !== undefined && Array.from({ length: length }, (_, i) => value[i]).every((v: any) => typeof v === 'number' || typeof v === 'bigint');
    for (let i = 0; i < length; i += columns) {
      const max = Math.min(i + columns, length);
      let row = '', j = i;
      for (; j < max - 1; j++) {
        const pad = widths[j - i] + output[j].length - lengths[j];
        row += start ? `${output[j]}, `.padStart(pad, ' ') : `${output[j]}, `.padEnd(pad, ' ');
      }
      row += start ? output[j].padStart(widths[j - i] + output[j].length - lengths[j] - 2, ' ') : output[j];
      rows.push(row);
    }
    if (length < output.length) rows.push(output[length]);
    return rows;
  }
  return output;
}

function reduce(context: any, output: string[], base: string, braces: string[], list: boolean, recurse: number, value: any): string {
  if (context.compact !== true) {
    if (typeof context.compact === 'number' && context.compact >= 1) {
      const entries = output.length;
      if (list && entries > 6) output = group(context, output, value);
      if (context.currentDepth - recurse < context.compact && entries === output.length) {
        const start = output.length + context.indentation + braces[0].length + base.length + 10;
        let total = output.length + start;
        for (const item of output) { total += context.colors ? visible(item).length : item.length; if (total > context.breakLength) break; }
        if (total <= context.breakLength) {
          const joined = output.join(', ');
          if (!joined.includes('\n') && (base === '' || !base.includes('\n'))) return `${base ? `${base} ` : ''}${braces[0]} ${joined} ${braces[1]}`;
        }
      }
    }
    const indent = `\n${' '.repeat(context.indentation)}`;
    return `${base ? `${base} ` : ''}${braces[0]}${indent}  ${output.join(`,${indent}  `)}${indent}${braces[1]}`;
  }
  return `${base ? `${base} ` : ''}${braces[0]} ${output.join(', ')} ${braces[1]}`;
}

export function formatWithOptions(options: any, ...args: any[]): string {
  const first = args[0];
  let at = 0, text = '', join = '';
  if (typeof first === 'string') {
    if (args.length === 1) return first;
    at = 1;
    text = first.includes('%') ? first.replace(/%[sdifjoOc%]/g, code => {
      if (code === '%%') return '%';
      if (at >= args.length) return code;
      const value = args[at++];
      switch (code) {
        case '%s':
          if (typeof value === 'bigint') return `${value}n`;
          if (typeof value === 'object' && value !== null && !(typeof value.toString === 'function' && value.toString !== Object.prototype.toString && value.toString !== Error.prototype.toString && !Array.isArray(value) && Object.hasOwn(value.constructor?.prototype ?? {}, 'toString'))) return inspect(value, { ...options, depth: 0, colors: false, compact: 3 });
          return Object.is(value, -0) ? '-0' : String(value);
        case '%d': return typeof value === 'bigint' ? `${value}n` : typeof value === 'symbol' ? 'NaN' : typeof value === 'object' ? 'NaN' : Object.is(Number(value), -0) ? '-0' : String(Number(value));
        case '%i': return typeof value === 'bigint' ? `${value}n` : typeof value === 'symbol' || typeof value === 'object' ? 'NaN' : String(parseInt(value));
        case '%f': return typeof value === 'symbol' ? 'NaN' : String(parseFloat(value));
        case '%j': try { return JSON.stringify(value); } catch { return '[Circular]'; }
        case '%o': return inspect(value, { ...options, showHidden: true, showProxy: true, depth: 4 });
        case '%O': return inspect(value, options);
      }
      return '';
    }) : first;
    join = ' ';
  }
  for (; at < args.length; at++) {
    text += join + (typeof args[at] === 'string' ? args[at] : inspect(args[at], options));
    join = ' ';
  }
  return text;
}
export const format = (...args: any[]): string => formatWithOptions(undefined, ...args);
