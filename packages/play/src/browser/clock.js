// `page.clock` in a document: its own Date, timers, frames and performance.now, which behave as those of Playwright's clock do
// (packages/injected/src/clock.ts), also in what looks odd: a turn of the real event loop passes between two timers.
(() => {
  if (globalThis.__pwClock) return;
  const g = globalThis, { Promise, Object, Map, Math, Number, Symbol, Error, TypeError, console } = g;
  const NativeDate = g.Date, NativeIntl = g.Intl, watch = g.performance;
  const setNative = g.setTimeout.bind(g), clearNative = g.clearTimeout.bind(g), evaluate = g.eval;
  const LONGEST = 2 ** 31 - 1, FIRST_ID = 1e12;
  const real = () => Math.ceil(watch.now());

  let time = 0, isFixed = false, ticks = 0, origin = -1, inTimer = false, nextId = FIRST_ID;
  let synced;  // The real time at the last look; undefined while the clock stands still.
  let alarm;   // The real timer that waits for the first of ours: { at, cancel, running }.
  let log = [];  // What the test did to the clock before this document was there.
  const timers = new Map();

  const setTime = t => { time = t; isFixed = false; if (origin < 0) origin = t; };
  const advance = to => { if (ticks > to) return; if (!isFixed) time += to - ticks; ticks = to; };
  const sync = () => {
    if (synced === undefined) return;
    const now = real();
    if (now > synced) { advance(ticks + now - synced); synced = now; }
  };
  const first = until => {
    let found;
    for (const t of timers.values()) {
      if (until !== undefined && t.at > until) continue;
      if (!found || t.at < found.at || (t.at === found.at && (t.made < found.made || (t.made === found.made && t.id < found.id)))) found = t;
    }
    return found;
  };
  const fire = async t => {
    advance(t.at);
    if (t.type === 'Interval') t.at += t.delay; else timers.delete(t.id);
    inTimer = true;
    try {
      let failed, error;
      try {
        if (typeof t.run !== 'function') evaluate(t.run);
        else if (t.type === 'AnimationFrame') t.run.apply(null, [ticks]);
        else if (t.type === 'IdleCallback') t.run.apply(null, [{ didTimeout: false, timeRemaining: () => 0 }]);
        else t.run.apply(null, t.args);
      } catch (e) { failed = true; error = e; }
      await new Promise(f => setNative(f));
      return failed && { error };
    } finally { inTimer = false; }
  };
  const runTo = async to => {
    to = Math.ceil(to);
    if (ticks > to) return;
    let failure;
    for (let t; (t = first(to)); ) { const wrong = await fire(t); failure ||= wrong; }
    advance(to);
    if (failure) throw failure.error;
  };
  const wake = () => {
    if (alarm?.running) return;
    const t = first();
    let at = Math.min(t ? t.at : ticks + LONGEST, ticks + 100);
    if (alarm) { at = Math.min(alarm.at, at); alarm.cancel(); }
    const mine = { at, cancel: () => clearNative(id) };
    const id = setNative(() => {
      sync();
      mine.running = runTo(ticks).catch(e => console.error(e));
      mine.running.then(() => { alarm = undefined; if (synced !== undefined) wake(); });
    }, at - ticks);
    alarm = mine;
  };
  const resume = () => { synced = real(); wake(); };
  const pause = async () => { synced = undefined; if (alarm) { alarm.cancel(); await alarm.running; } alarm = undefined; };
  const still = async run => {
    if (synced === undefined) return run();
    await pause();
    try { await run(); } finally { resume(); }
  };
  const jumpTo = async to => {
    if (to < ticks) throw new Error('Cannot fast-forward to the past');
    for (const t of timers.values()) if (to > t.at) t.at = to;
    await runTo(to);
  };

  const replay = () => {
    if (!log.length) return;
    const entries = log;
    log = [];
    let last = -1, isPaused = false;
    for (const { command, at, value } of entries) {
      if (!isPaused && last !== -1) advance(ticks + at - last);
      last = at;
      if (command === 'fastForward' || command === 'runFor') advance(ticks + value);
      else if (command === 'resume') isPaused = false;
      else {
        if (command === 'pauseAt') isPaused = true;
        setTime(value);
        if (command === 'setFixedTime') isFixed = true;
      }
    }
    if (isPaused) { synced = undefined; return; }
    if (last > 0) advance(ticks + NativeDate.now() - last);
    resume();
  };
  const commands = {
    install: setTime,
    setSystemTime: setTime,
    setFixedTime: t => { setTime(t); isFixed = true; },
    resume,
    runFor: by => { if (by < 0) throw new TypeError('Negative ticks are not supported'); return still(() => runTo(ticks + by)); },
    fastForward: by => still(() => jumpTo(ticks + (by | 0))),
    pauseAt: async t => { await pause(); await jumpTo(ticks + t - time); },
  };

  const now = () => { replay(); sync(); return time; };
  const add = (type, run, delay, args = []) => {
    replay();
    if ((type === 'AnimationFrame' || type === 'IdleCallback') && !run) throw new Error(`Callback must be provided to request${type} calls`);
    if ((type === 'Timeout' || type === 'Interval') && !run && delay === undefined) throw new Error('Callback must be provided to timer calls');
    delay = delay ? +delay : 0;
    if (!Number.isFinite(delay)) delay = 0;
    delay = Math.max(0, delay > LONGEST ? 1 : delay);
    const id = nextId++;
    timers.set(id, { type, run, args, delay, at: ticks + (delay || (inTimer ? 1 : 0)), made: ticks, id });
    if (synced !== undefined) wake();
    return id;
  };
  const isFrame = type => type === 'IdleCallback' || type === 'AnimationFrame';
  const remove = type => given => {
    if (!given) return;
    replay();
    const t = timers.get(Number(given));
    if (!t) return;
    if (t.type !== type && (isFrame(t.type) || isFrame(type)))
      throw new Error(`Cannot clear timer: timer created with ${isFrame(t.type) ? 'request' : 'set'}${t.type}() but cleared with ${isFrame(type) ? 'cancel' : 'clear'}${type}()`);
    timers.delete(t.id);
  };

  function ClockDate(...args) {
    if (!(this instanceof ClockDate)) return new NativeDate(now()).toString();
    return args.length ? new NativeDate(...args) : new NativeDate(now());
  }
  Object.assign(ClockDate, NativeDate);
  ClockDate.now = () => now();
  ClockDate.toString = () => NativeDate.toString();
  ClockDate.prototype = NativeDate.prototype;
  ClockDate.parse = NativeDate.parse;
  ClockDate.UTC = NativeDate.UTC;
  ClockDate.isFake = true;
  g.Date = ClockDate;

  const intl = {};
  for (const key of Object.getOwnPropertyNames(NativeIntl)) intl[key] = NativeIntl[key];
  intl.DateTimeFormat = function (...args) {
    const f = new NativeIntl.DateTimeFormat(...args);
    return {
      formatRange: f.formatRange.bind(f),
      formatRangeToParts: f.formatRangeToParts.bind(f),
      resolvedOptions: f.resolvedOptions.bind(f),
      format: date => f.format(date || now()),
      formatToParts: date => f.formatToParts(date || now()),
    };
  };
  intl.DateTimeFormat.prototype = Object.create(NativeIntl.DateTimeFormat.prototype);
  intl.DateTimeFormat.supportedLocalesOf = NativeIntl.DateTimeFormat.supportedLocalesOf;
  g.Intl = intl;

  g.setTimeout = (run, delay, ...args) => add('Timeout', run, delay, args);
  g.setInterval = (run, delay, ...args) => add('Interval', run, delay, args);
  g.requestAnimationFrame = run => { replay(); return add('AnimationFrame', run, 16 - (ticks % 16)); };
  g.requestIdleCallback = (run, options) => {
    const quiet = timers.size > 0 ? 50 : 0;
    return add('IdleCallback', run, options?.timeout ? Math.min(options.timeout, quiet) : quiet);
  };
  g.clearTimeout = remove('Timeout');
  g.clearInterval = remove('Interval');
  g.cancelAnimationFrame = remove('AnimationFrame');
  g.cancelIdleCallback = remove('IdleCallback');

  const performance = { now: () => { replay(); sync(); return ticks; } };
  Object.defineProperty(performance, 'timeOrigin', { get: () => origin || 0, enumerable: true, configurable: true });
  for (const key of Object.keys(Object.getPrototypeOf(watch)))
    if (key !== 'now' && key !== 'timeOrigin') performance[key] = /^getEntries/.test(key) ? () => [] : () => {};
  g.performance = performance;
  const stamp = Symbol('playwrightEventTimeStamp');
  Object.defineProperty(g.Event.prototype, 'timeStamp', { get() { return (this[stamp] ||= performance.now()); } });

  g.__pwClock = {
    log: (command, at, value) => { log.push({ command, at, value }); },
    run: (command, value) => { replay(); return commands[command](value); },
  };
  resume();
})()
