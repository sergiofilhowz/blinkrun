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
  await ask(async () => (Object.getOwnPropertyNames(Performance.prototype).sort().join()));
  await ask(async () => (Object.getOwnPropertyNames(performance).sort().join()));
  await ask(async () => (PerformanceObserver.supportedEntryTypes));
  await ask(async () => {const m=performance.mark('a',{startTime:5,detail:{x:1}}); return [m.startTime,m.detail,m.detail===m.detail,Object.keys(m.toJSON())]});
  await ask(async () => (performance.mark('a',{startTime:-5})));
  await ask(async () => (performance.mark('navigationStart')));
  await ask(async () => (new PerformanceMark('b',{startTime:3}).startTime));
  await ask(async () => (performance.mark()));
  await ask(async () => (performance.measure('m','zz')));
  await ask(async () => {const m=performance.measure('m',{start:1,end:4,detail:7}); return [m.startTime,m.duration,m.detail]});
  await ask(async () => {const m=performance.measure('m',{start:1,duration:4}); return [m.startTime,m.duration,m.detail]});
  await ask(async () => {const m=performance.measure('m',{end:9,duration:4}); return [m.startTime,m.duration,m.detail]});
  await ask(async () => (performance.measure('m',{start:1,end:2,duration:4})));
  await ask(async () => (performance.measure('m',{detail:4})));
  await ask(async () => (performance.measure('m',{start:1},'a')));
  await ask(async () => (performance.measure('m',{start:-1})));
  await ask(async () => (performance.measure('m',{}).startTime));
  await ask(async () => {const m=performance.measure('m',undefined,'navigationStart'); return [m.startTime,m.duration]});
  await ask(async () => {const m=performance.measure('m','fetchStart'); return [m.startTime]});
  await ask(async () => (performance.measure('m','redirectStart')));
  await ask(async () => (performance.measure()));
  await ask(async () => {performance.mark('a');performance.mark('b');performance.clearMarks('a'); const n=performance.getEntriesByType('mark').length; performance.clearMarks(); return [n,performance.getEntriesByType('mark').length]});
  await ask(async () => {const l=[]; const o=new PerformanceObserver((list,ob,opts)=>{l.push([String(list),list.getEntries().map(e=>e.name),ob===o,JSON.stringify(opts)])}); o.observe({entryTypes:['mark']}); performance.mark('x'); performance.mark('y'); l.push('sync'); await new Promise(r=>setTimeout(r,50)); return l});
  await ask(async () => {const l=[]; performance.mark('x'); const o=new PerformanceObserver((list,ob,opts)=>{l.push([list.getEntriesByType('mark').map(e=>e.name),JSON.stringify(opts)])}); o.observe({type:'mark',buffered:true}); l.push(o.takeRecords().length); await new Promise(r=>setTimeout(r,50)); return l});
  await ask(async () => {const o=new PerformanceObserver(()=>{}); o.observe({type:'mark',entryTypes:['mark']})});
  await ask(async () => {const o=new PerformanceObserver(()=>{}); o.observe({})});
  await ask(async () => {const o=new PerformanceObserver(()=>{}); o.observe()});
  await ask(async () => {const o=new PerformanceObserver(()=>{}); o.observe({entryTypes:['foo']}); return 'ok'});
  await ask(async () => {const o=new PerformanceObserver(()=>{}); o.observe({type:'mark'}); o.observe({entryTypes:['mark']})});
  await ask(async () => {const o=new PerformanceObserver(()=>{}); o.observe({entryTypes:['mark']}); o.observe({type:'mark'})});
  await ask(async () => {const o=new PerformanceObserver(()=>{}); o.observe({entryTypes:['mark'],buffered:true}); return 1});
  await ask(async () => (new PerformanceObserver()));
  await ask(async () => (new PerformanceObserver(5)));
  await ask(async () => {return performance.getEntriesByType('visibility-state').map(e=>JSON.stringify(e))});
  await ask(async () => (JSON.stringify(performance.navigation)));
  await ask(async () => ([String(performance.memory),performance.memory&&Object.getOwnPropertyNames(Object.getPrototypeOf(performance.memory)).join()]));
  await ask(async () => ([String(performance.eventCounts),performance.eventCounts.size,[...performance.eventCounts.keys()].join(),performance.eventCounts.get('click'),performance.interactionCount]));
  await ask(async () => (performance.setResourceTimingBufferSize(5)));
  await ask(async () => {await fetch('data:,abc'); return performance.getEntriesByType('resource').map(e=>JSON.stringify(e))});
  await ask(async () => {const u=URL.createObjectURL(new Blob(['abc'])); await fetch(u); return performance.getEntriesByType('resource').map(e=>JSON.stringify(e))});
  await ask(async () => (performance.getEntriesByName()));
  await ask(async () => (structuredClone(performance.mark('a',{detail:3}))));
  await ask(async () => (Object.getOwnPropertyNames(PerformanceResourceTiming.prototype).sort().join()));
  await ask(async () => (Object.getOwnPropertyNames(PerformanceNavigationTiming.prototype).sort().join()));
  await ask(async () => (Object.getOwnPropertyNames(PerformanceEntry.prototype).sort().join()));
  await ask(async () => (Object.getOwnPropertyNames(PerformanceEventTiming.prototype).sort().join()));
  await ask(async () => (Object.getOwnPropertyNames(window).filter(n=>/^(Perf|LargestC|LayoutS|Visibility|Task|Interaction)/.test(n)).sort().join()));
  await ask(async () => (await performance.measureUserAgentSpecificMemory?.()));
  return out;
})()
