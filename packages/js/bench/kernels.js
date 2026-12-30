// Small programs, each about one thing. A kernel gives how many operations it did.
var kernels = {
  loop() { let s = 0; for (let i = 0; i < 1000000; i++) s = (s + i) | 0; sink = s; return 1000000; },
  doubles() { let x = 0.5; for (let i = 0; i < 500000; i++) x = x * 1.0000001 + 0.1; sink = x; return 500000; },
  call_fib() { sink = fib(24); return 75025 * 2 - 1; },
  call_method() { const o = new Counter(); for (let i = 0; i < 300000; i++) o.add(i); sink = o.n; return 300000; },
  call_closure() { let n = 0; const f = (x) => { n += x; }; for (let i = 0; i < 300000; i++) f(i); sink = n; return 300000; },
  make_closure() { let f; for (let i = 0; i < 200000; i++) f = () => i; sink = f(); return 200000; },
  get_property() { const o = { a: 1, b: 2, c: 3 }; let s = 0; for (let i = 0; i < 250000; i++) s = (s + o.a + o.b + o.c + o.a) | 0; sink = s; return 1000000; },
  set_property() { const o = { a: 1, b: 2 }; for (let i = 0; i < 500000; i++) { o.a = i; o.b = i; } sink = o.a; return 1000000; },
  get_inherited() { const o = new Leaf(); let s = 0; for (let i = 0; i < 300000; i++) s += o.deep; sink = s; return 300000; },
  get_polymorphic() { const l = [{ x: 1 }, { y: 1, x: 2 }, { z: 1, y: 1, x: 3 }, { w: 0, z: 1, y: 1, x: 4 }]; let s = 0; for (let i = 0; i < 300000; i++) s += l[i & 3].x; sink = s; return 300000; },
  getter() { const o = { get v() { return 1; } }; let s = 0; for (let i = 0; i < 200000; i++) s += o.v; sink = s; return 200000; },
  array_read() { const a = numbers; let s = 0; for (let k = 0; k < 100; k++) for (let i = 0; i < a.length; i++) s = (s + a[i]) | 0; sink = s; return 100 * a.length; },
  array_write() { const a = numbers.slice(); for (let k = 0; k < 100; k++) for (let i = 0; i < a.length; i++) a[i] = k; sink = a[5]; return 100 * a.length; },
  array_push() { const a = []; for (let i = 0; i < 300000; i++) a.push(i); sink = a.length; return 300000; },
  array_append() { const a = []; for (let i = 0; i < 300000; i++) a[i] = i; sink = a.length; return 300000; },
  array_shift() { const a = numbers.slice(); let s = 0; while (a.length) s += a.shift(); sink = s; return numbers.length; },
  array_for_of() { let s = 0; for (let k = 0; k < 50; k++) for (const v of numbers) s += v; sink = s; return 50 * numbers.length; },
  array_callbacks() { let s = 0; for (let k = 0; k < 20; k++) { numbers.forEach((v) => { s += v; }); s += numbers.map((v) => v + 1).filter((v) => v & 1).length; } sink = s; return 60 * numbers.length; },
  array_sort() { const a = shuffled.slice(); a.sort((x, y) => x - y); sink = a[7]; return a.length; },
  typed_array() { const a = new Uint32Array(1000); for (let k = 0; k < 200; k++) for (let i = 0; i < 1000; i++) a[i] = a[i] + k; sink = a[9]; return 200000; },
  string_append() { let s = ''; for (let i = 0; i < 200000; i++) s += 'ab'; sink = s.charCodeAt(77777); return 200000; },
  string_template() { let n = 0; for (let i = 0; i < 100000; i++) n += `item-${i}:${n & 7}`.length; sink = n; return 100000; },
  string_scan() { let h = 0; for (let k = 0; k < 10; k++) for (let i = 0; i < text.length; i++) h = (h * 31 + text.charCodeAt(i)) | 0; sink = h; return 10 * text.length; },
  string_index() { let n = 0; for (let k = 0; k < 5; k++) for (let i = 0; i < text.length; i++) if (text[i] === 'e') n++; sink = n; return 5 * text.length; },
  string_slices() { let n = 0; for (let i = 0; i < 100000; i++) n += text.substring(i % 1000, i % 1000 + 20).length; sink = n; return 100000; },
  string_split() { let n = 0; for (let k = 0; k < 10; k++) n += text.split(' ').join('-').length; sink = n; return 10 * 4000; },
  string_keys() { const o = {}; for (let i = 0; i < 50000; i++) o['k' + (i % 5000)] = i; sink = o.k77; return 50000; },
  map_get_set() { const m = new Map(); for (let i = 0; i < 100000; i++) m.set(i, i); let s = 0; for (let i = 0; i < 100000; i++) s += m.get(i); sink = s; return 200000; },
  map_strings() { const m = new Map(); for (let k = 0; k < 20; k++) for (const w of words) m.set(w, (m.get(w) || 0) + 1); sink = m.size; return 40 * words.length; },
  set_has() { const m = new Set(numbers); let n = 0; for (let k = 0; k < 20; k++) for (let i = 0; i < 10000; i++) if (m.has(i * 2)) n++; sink = n; return 200000; },
  try_catch() { let n = 0; for (let i = 0; i < 300000; i++) { try { n += i; } catch (e) { n = 0; } } sink = n; return 300000; },
  throw_catch() { let n = 0; for (let i = 0; i < 20000; i++) { try { throw oops; } catch (e) { n++; } } sink = n; return 20000; },
  make_error() { let n = 0; for (let i = 0; i < 20000; i++) { try { throw new Error('x'); } catch (e) { n++; } } sink = n; return 20000; },
  spread_call() { const a = [1, 2, 3]; let s = 0; for (let i = 0; i < 100000; i++) s += sum(...a); sink = s; return 100000; },
  spread_array() { const a = [1, 2, 3, 4]; let n = 0; for (let i = 0; i < 100000; i++) n += [...a, i].length; sink = n; return 100000; },
  spread_object() { const o = { a: 1, b: 2, c: 3 }; let n = 0; for (let i = 0; i < 100000; i++) n += ({ ...o, d: i }).d; sink = n; return 100000; },
  destructure_array() { let s = 0; const p = [1, 2]; for (let i = 0; i < 200000; i++) { const [a, b] = p; s += a + b; } sink = s; return 200000; },
  destructure_object() { let s = 0; const p = { a: 1, b: 2 }; for (let i = 0; i < 200000; i++) { const { a, b, c = 3 } = p; s += a + b + c; } sink = s; return 200000; },
  make_object() { let o; for (let i = 0; i < 300000; i++) o = { x: i, y: 1, z: 2 }; sink = o.x; return 300000; },
  make_array() { let o; for (let i = 0; i < 300000; i++) o = [i, 1, 2]; sink = o[0]; return 300000; },
  make_class() { let o; for (let i = 0; i < 200000; i++) o = new Point(i, 1); sink = o.x; return 200000; },
  make_fields() { let o; for (let i = 0; i < 100000; i++) o = new Fields(); sink = o.a; return 100000; },
  make_derived() { let o; for (let i = 0; i < 100000; i++) o = new Point3(i, 1, 2); sink = o.z; return 100000; },
  private_field() { const o = new Secret(); for (let i = 0; i < 300000; i++) o.add(i); sink = o.n; return 300000; },
  for_in() { const o = { a: 1, b: 2, c: 3, d: 4 }; let n = 0; for (let i = 0; i < 50000; i++) for (const k in o) n += o[k]; sink = n; return 200000; },
  switch_strings() { let n = 0; const l = ['alpha', 'beta', 'gamma', 'delta']; for (let i = 0; i < 300000; i++) { switch (l[i & 3]) { case 'alpha': n += 1; break; case 'beta': n += 2; break; case 'gamma': n += 3; break; default: n += 4; } } sink = n; return 300000; },
  generator() { let s = 0; for (const v of count(100000)) s += v; sink = s; return 100000; },
  json() { const t = JSON.stringify(tree); let n = 0; for (let i = 0; i < 20; i++) n += JSON.stringify(JSON.parse(t)).length; sink = n; return 20 * 1365; },
  regexp() { const r = /(\w+)@(\w+)\.com/g; let n = 0; for (let i = 0; i < 200; i++) n += mail.replace(r, '$2').length; sink = n; return 200 * 50; },
  tree_walk() { let n = 0; for (let i = 0; i < 40; i++) n += walk(tree); sink = n; return 40 * 1365; },
  richards() { return richards(); },
};

var sink;
function fib(n) { return n < 2 ? n : fib(n - 1) + fib(n - 2); }
class Counter { constructor() { this.n = 0; } add(x) { this.n += x; return this; } }
class Root { get none() { return 0; } }
Root.prototype.deep = 1;
class Middle extends Root {}
class Leaf extends Middle {}
class Point { constructor(x, y) { this.x = x; this.y = y; } }
class Point3 extends Point { constructor(x, y, z) { super(x, y); this.z = z; } }
class Fields { a = 1; b = 'x'; c = null; }
class Secret { #n = 0; add(x) { this.#n += x; } get n() { return this.#n; } }
function sum(a, b, c) { return a + b + c; }
function* count(n) { for (let i = 0; i < n; i++) yield i; }
var oops = { message: 'x' };
var numbers = Array.from({ length: 10000 }, (_, i) => i);
var shuffled = numbers.map((v) => (v * 7919) % 10007);
var words = 'the quick brown fox jumps over the lazy dog and runs away from every angry bear it meets there'.split(' ');
var text = Array.from({ length: 4000 }, (_, i) => words[i % words.length]).join(' ');
var mail = Array.from({ length: 50 }, (_, i) => `user${i}@host${i}.com`).join(', ');
var tree = (function make(depth) { return { name: 'n' + depth, size: depth * 1.5, kids: depth ? [make(depth - 1), make(depth - 1), make(depth - 1), make(depth - 1)] : [] }; })(5);
function walk(t) { let n = t.name.length + t.size; for (const k of t.kids) n += walk(k); return n; }

// Richards: the scheduler of an operating system, after Martin Richards' benchmark.
function richards() {
  const IDLE = 0, WORKER = 1, HANDLER_A = 2, HANDLER_B = 3, DEVICE_A = 4, DEVICE_B = 5;
  const DEV = 0, WORK = 1;
  class Packet { constructor(link, id, kind) { this.link = link; this.id = id; this.kind = kind; this.a1 = 0; this.a2 = new Array(4); }
    addTo(queue) { this.link = null; if (queue === null) return this; let next = queue, peek; while ((peek = next.link) !== null) next = peek; next.link = this; return queue; } }
  class Block { constructor(link, id, pri, queue, task) { this.link = link; this.id = id; this.pri = pri; this.queue = queue; this.task = task; this.state = queue === null ? 2 : 3; }
    setRunning() { this.state = 0; } notHeld() { this.state &= -5; } held() { this.state |= 4; }
    isHeldOrSuspended() { return (this.state & 4) !== 0 || this.state === 2; } suspend() { this.state |= 2; } ready() { this.state |= 1; }
    run() { let p; if (this.state === 3) { p = this.queue; this.queue = p.link; this.state = this.queue === null ? 0 : 1; } else p = null; return this.task.run(p); }
    check(task, p) { if (this.queue === null) { this.queue = p; this.ready(); if (this.pri > task.pri) return this; } else this.queue = p.addTo(this.queue); return task; } }
  class Scheduler { constructor() { this.queued = 0; this.holds = 0; this.blocks = new Array(6).fill(null); this.list = null; this.current = null; this.id = 0; this.steps = 0; }
    add(id, pri, queue, task) { this.current = new Block(this.list, id, pri, queue, task); this.list = this.current; this.blocks[id] = this.current; }
    schedule() { this.current = this.list; while (this.current !== null) { this.steps++; if (this.current.isHeldOrSuspended()) this.current = this.current.link; else { this.id = this.current.id; this.current = this.current.run(); } } }
    release(id) { const t = this.blocks[id]; if (t === null) return t; t.notHeld(); return t.pri > this.current.pri ? t : this.current; }
    hold() { this.holds++; this.current.held(); return this.current.link; }
    suspend() { this.current.suspend(); return this.current; }
    queue(p) { const t = this.blocks[p.id]; if (t === null) return t; this.queued++; p.link = null; p.id = this.id; return t.check(this.current, p); } }
  class Idle { constructor(s, v, n) { this.s = s; this.v = v; this.n = n; }
    run() { this.n--; if (this.n === 0) return this.s.hold(); if ((this.v & 1) === 0) { this.v = this.v >> 1; return this.s.release(DEVICE_A); } this.v = (this.v >> 1) ^ 0xD008; return this.s.release(DEVICE_B); } }
  class Device { constructor(s) { this.s = s; this.p = null; }
    run(p) { if (p === null) { if (this.p === null) return this.s.suspend(); const v = this.p; this.p = null; return this.s.queue(v); } this.p = p; return this.s.hold(); } }
  class Worker { constructor(s, a, b) { this.s = s; this.a = a; this.b = b; }
    run(p) { if (p === null) return this.s.suspend(); this.a = this.a === HANDLER_A ? HANDLER_B : HANDLER_A; p.id = this.a; p.a1 = 0;
      for (let i = 0; i < 4; i++) { this.b++; if (this.b > 26) this.b = 1; p.a2[i] = this.b; } return this.s.queue(p); } }
  class Handler { constructor(s) { this.s = s; this.a = null; this.b = null; }
    run(p) { if (p !== null) { if (p.kind === WORK) this.a = p.addTo(this.a); else this.b = p.addTo(this.b); }
      if (this.a !== null) { const count = this.a.a1; let v; if (count < 4) { if (this.b !== null) { v = this.b; this.b = this.b.link; v.a1 = this.a.a2[count]; this.a.a1 = count + 1; return this.s.queue(v); } }
        else { v = this.a; this.a = this.a.link; return this.s.queue(v); } } return this.s.suspend(); } }
  const s = new Scheduler();
  s.add(IDLE, 0, null, new Idle(s, 1, 2000)); s.current.setRunning();
  let q = new Packet(null, WORKER, WORK); q = new Packet(q, WORKER, WORK); s.add(WORKER, 1000, q, new Worker(s, HANDLER_A, 0));
  for (const [id, device, pri] of [[HANDLER_A, DEVICE_A, 2000], [HANDLER_B, DEVICE_B, 3000]]) { q = new Packet(null, device, DEV); q = new Packet(q, device, DEV); q = new Packet(q, device, DEV); s.add(id, pri, q, new Handler(s)); }
  s.add(DEVICE_A, 4000, null, new Device(s)); s.add(DEVICE_B, 5000, null, new Device(s));
  s.schedule();
  if (s.queued !== 4641 && s.queued !== 4647) sink = s.queued;
  sink = s.queued + ':' + s.holds;
  return s.steps;
}
