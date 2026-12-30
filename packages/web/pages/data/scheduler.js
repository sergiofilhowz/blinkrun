(async () => {
  // Each question is an expression or a body; its text is its name.
  const show = (v) => {
    try {
      if (v instanceof DOMException) return `DOM ${v.name}: ${v.message}`;
      if (v instanceof Error) return `${v.name}: ${v.message}`;
      if (typeof v === "function") return `function ${v.name}`;
      if (v && typeof v === "object") return Object.prototype.toString.call(v) + JSON.stringify(v);
      return typeof v === "string" ? JSON.stringify(v) : typeof v === "bigint" ? `${v}n` : Object.is(v, -0) ? "-0" : String(v);
    } catch { return "unshowable"; }
  };
  const out = {};
  let count = 0;
  const ask = async (f) => {
    const name = `${++count} ${String(f).replace(/^async \(\) => \(?/, "").replace(/\s+/g, " ").slice(0, 70)}`;
    let timer;
    const late = new Promise((_, no) => { timer = setTimeout(() => no(new Error("TIMEOUT")), 4000); });
    try { out[name] = show(await Promise.race([f(), late])); } catch (e) { out[name] = "THROWS " + show(e); }
    clearTimeout(timer);
  };
  await ask(async () => ([String(scheduler), scheduler === scheduler, Object.getOwnPropertyNames(Scheduler.prototype).sort().join(), Object.getOwnPropertyNames(TaskController.prototype).sort().join(), Object.getOwnPropertyNames(TaskSignal.prototype).sort().join(), Object.getOwnPropertyNames(TaskSignal).sort().join(), Object.getOwnPropertyNames(TaskPriorityChangeEvent.prototype).sort().join(), Scheduler.prototype.postTask.length, Scheduler.prototype.yield.length]));
  await ask(async () => (new Scheduler()));
  await ask(async () => (new TaskSignal()));
  await ask(async () => (scheduler.postTask()));
  await ask(async () => (scheduler.postTask(1)));
  await ask(async () => (await scheduler.postTask(() => 5)));
  await ask(async () => (await scheduler.postTask(async () => 6)));
  await ask(async () => (await scheduler.postTask(() => { throw new RangeError('mine') })));
  await ask(async () => (await scheduler.postTask(() => 1, { priority: 'x' })));
  await ask(async () => (await scheduler.postTask(() => 1, { delay: -1 })));
  await ask(async () => (await scheduler.postTask(() => 1, { signal: 1 })));
  await ask(async () => (await scheduler.postTask(() => 1, { signal: AbortSignal.abort() })));
  await ask(async () => (await scheduler.postTask(() => 1, { signal: AbortSignal.abort('why') })));
  await ask(async () => { const l = []; await Promise.all(['background', 'user-visible', 'user-blocking', 'background', 'user-visible', 'user-blocking'].map((priority, i) => scheduler.postTask(() => l.push(priority + i), { priority }))); return l });
  await ask(async () => { const l = []; const a = scheduler.postTask(() => l.push('late'), { delay: 30 }); const b = scheduler.postTask(() => l.push('soon')); await a; return l });
  await ask(async () => { const l = []; const c = new TaskController({ priority: 'background' }); l.push(c.signal.priority, String(c), String(c.signal), c.signal instanceof AbortSignal, c instanceof AbortController); c.signal.onprioritychange = (e) => l.push(e.constructor.name, e.type, e.previousPriority, e.target === c.signal, e.bubbles, e.cancelable, c.signal.priority); const a = scheduler.postTask(() => l.push('controlled'), { signal: c.signal }); const b = scheduler.postTask(() => l.push('visible')); c.setPriority('user-blocking'); c.setPriority('user-blocking'); await a; await b; return l });
  await ask(async () => { const l = []; const c = new TaskController(); l.push(c.signal.priority); const a = scheduler.postTask(() => l.push('never'), { signal: c.signal }).catch(e => l.push(`${e.name}: ${e.message}`)); c.abort(); await a; l.push(c.signal.aborted); try { c.setPriority('background') } catch (e) { l.push(String(e)) } return l });
  await ask(async () => (new TaskController({ priority: 'x' })));
  await ask(async () => (new TaskController(1)));
  await ask(async () => { const c = new TaskController(); c.setPriority() });
  await ask(async () => { const c = new TaskController(); c.setPriority('x') });
  await ask(async () => { const c = new TaskController(); c.signal.onprioritychange = () => c.setPriority('background'); c.setPriority('user-blocking') });
  await ask(async () => { const l = []; scheduler.postTask(async () => { l.push('a1'); await scheduler.yield(); l.push('a2') }); scheduler.postTask(() => l.push('b')); await scheduler.postTask(() => l.push('c'), { priority: 'background' }); return l });
  await ask(async () => { const l = []; scheduler.postTask(async () => { l.push('a1'); await scheduler.yield(); l.push('a2') }, { priority: 'background' }); scheduler.postTask(() => l.push('b'), { priority: 'background' }); scheduler.postTask(() => l.push('v')); await scheduler.postTask(() => l.push('c'), { priority: 'background' }); return l });
  await ask(async () => { const l = []; setTimeout(() => l.push('timer')); await scheduler.yield(); l.push('yielded'); await new Promise(d => setTimeout(d, 5)); return l });
  await ask(async () => { const c = new TaskController({ priority: 'background' }); const s = TaskSignal.any([c.signal], { priority: 'user-blocking' }); const t = TaskSignal.any([], { priority: c.signal }); const l = [String(s), s.priority, t.priority]; t.onprioritychange = (e) => l.push('changed ' + t.priority); c.setPriority('user-visible'); c.abort('x'); l.push(s.aborted, s.reason, t.aborted); return l });
  await ask(async () => (TaskSignal.any()));
  await ask(async () => (TaskSignal.any([1])));
  await ask(async () => { const e = new TaskPriorityChangeEvent('t', { previousPriority: 'background' }); return [e.type, e.previousPriority, e.bubbles] });
  await ask(async () => (new TaskPriorityChangeEvent('t')));
  await ask(async () => (new TaskPriorityChangeEvent('t', {})));
  await ask(async () => { const l = []; setTimeout(() => l.push('t1')); scheduler.postTask(() => l.push('visible')); scheduler.postTask(() => l.push('blocking'), { priority: 'user-blocking' }); scheduler.postTask(() => l.push('background'), { priority: 'background' }); const m = new MessageChannel(); m.port1.onmessage = () => l.push('message'); m.port2.postMessage(1); await new Promise(d => setTimeout(d, 30)); return l.filter(x => x !== 't1' && x !== 'message') });
  return out;
})()
