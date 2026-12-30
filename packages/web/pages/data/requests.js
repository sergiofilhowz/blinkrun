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
  await ask(async () => ([...new Headers([['b','1'],['A',' 2 '],['a','3'],['set-cookie','x'],['Set-Cookie','y']])]));
  await ask(async () => (new Headers({a:'1'}).get('a b')));
  await ask(async () => (new Headers().set('a')));
  await ask(async () => (new Headers().has('')));
  await ask(async () => {const h=new Headers({a:1}); h.delete('b c')});
  await ask(async () => {const h=new Headers({a:1}); return [h.get('A'),h.has('A'),h.get('x'),h.getSetCookie()]});
  await ask(async () => {const r=new Response('x'); return [...r.headers]});
  await ask(async () => {const r=Response.error(); r.headers.set('a','b')});
  await ask(async () => {const r=await fetch('data:,x'); r.headers.append('a','b')});
  await ask(async () => {const q=new Request('/x',{headers:{'Cookie':'1','X-A':'2'}}); return [...q.headers]});
  await ask(async () => {const q=new Request('/x',{mode:'no-cors',headers:{'X-A':'2','Accept':'q','Content-Type':'text/plain','Content-Language':'x','Range':'bytes=0-'}}); return [...q.headers]});
  await ask(async () => {const q=new Request('/x',{method:'POST',body:'abc'}); return [...q.headers].concat([q.method,q.url,q.destination,q.referrer,q.referrerPolicy,q.mode,q.credentials,q.cache,q.redirect,q.integrity,q.keepalive,q.isHistoryNavigation,q.duplex,q.bodyUsed,String(q.body)])});
  await ask(async () => {const q=new Request('/x',{method:'POST',body:new URLSearchParams('a=1')}); return [...q.headers]});
  await ask(async () => {const q=new Request('/x',{method:'POST',body:new Blob(['a'],{type:'image/png'})}); return [...q.headers]});
  await ask(async () => {const q=new Request('/x',{method:'POST',body:new Blob(['a'])}); return [...q.headers]});
  await ask(async () => {const q=new Request('/x',{method:'POST',body:new Uint8Array(3)}); return [...q.headers]});
  await ask(async () => {const q=new Request('/x',{method:'POST',body:5}); return [...q.headers, await q.text()]});
  await ask(async () => {const q=new Request('/x',{method:'POST',body:null}); return [...q.headers, await q.text(), q.body]});
  await ask(async () => (new Request('/x',{body:'a'})));
  await ask(async () => (new Request('/x',{method:'HEAD',body:'a'})));
  await ask(async () => (new Request('/x',{method:'a b'})));
  await ask(async () => (new Request('/x',{method:'TRACE'})));
  await ask(async () => (new Request('/x',{method:'post'}).method));
  await ask(async () => (new Request('/x',{method:'patch'}).method));
  await ask(async () => (new Request('http://')));
  await ask(async () => (new Request('http://a:b@c/')));
  await ask(async () => (new Request()));
  await ask(async () => (new Request('/x',5)));
  await ask(async () => (new Request('/x',{mode:'navigate'})));
  await ask(async () => (new Request('/x',{mode:'foo'})));
  await ask(async () => (new Request('/x',{credentials:'foo'})));
  await ask(async () => (new Request('/x',{cache:'only-if-cached'})));
  await ask(async () => (new Request('/x',{redirect:'x'})));
  await ask(async () => (new Request('/x',{referrer:'http://other/'}).referrer));
  await ask(async () => (new Request('/x',{referrer:''}).referrer));
  await ask(async () => (new Request('/x',{referrer:'/abc#d'}).referrer));
  await ask(async () => (new Request('/x',{referrer:'http://'}).referrer));
  await ask(async () => (new Request('/x',{referrerPolicy:'x'})));
  await ask(async () => (new Request('/x',{signal:5})));
  await ask(async () => (new Request('/x',{signal:null}).signal.aborted));
  await ask(async () => (new Request('/x',{window:5})));
  await ask(async () => (new Request('/x',{window:null}).url));
  await ask(async () => (new Request('/x',{priority:'x'})));
  await ask(async () => (new Request('/x',{priority:'high'}).priority));
  await ask(async () => (new Request('/x',{duplex:'x'})));
  await ask(async () => (new Request('/x',{method:'POST',body:new ReadableStream()})));
  await ask(async () => (new Request('/x',{method:'POST',body:new ReadableStream(),duplex:'half'}).duplex));
  await ask(async () => (new Request('/x',{method:'POST',body:new ReadableStream(),duplex:'half',mode:'no-cors'}).duplex));
  await ask(async () => (new Request('/x',{method:'POST',body:new ReadableStream(),duplex:'half',keepalive:true})));
  await ask(async () => (new Request('/x',{mode:'no-cors',method:'PUT'})));
  await ask(async () => (new Request('/x',{integrity:'sha256-x',mode:'no-cors'}).integrity));
  await ask(async () => {const q=new Request('/x',{method:'POST',body:'abc'}); await q.text(); try{new Request(q)}catch(e){return e.message}});
  await ask(async () => {const q=new Request('/x',{method:'POST',body:'abc'}); await q.text(); try{q.clone()}catch(e){return e.message}});
  await ask(async () => {const q=new Request('/x',{method:'POST',body:'abc'}); await q.text(); try{await q.text()}catch(e){return e.message}});
  await ask(async () => {const q=new Request('/x',{method:'POST',body:'abc'}); await q.text(); try{await fetch(q)}catch(e){return e.message}});
  await ask(async () => {const q=new Request('/x',{method:'POST',body:'abc'}); const r=new Request(q); return [q.bodyUsed, await r.text()]});
  await ask(async () => {const q=new Request('/x',{method:'POST',body:'abc'}); const r=new Request(q,{method:'GET'});return r.method});
  await ask(async () => {const q=new Request('/x',{method:'POST',body:'abc'}); q.body.getReader(); try{q.clone()}catch(e){return e.message}});
  await ask(async () => {const q=new Request('/x',{method:'POST',body:'abc'}); q.body.getReader(); try{await q.text()}catch(e){return e.message}});
  await ask(async () => (new Request('/x#frag').url));
  await ask(async () => (Object.keys(new Request('/x'))));
  await ask(async () => (await new Request('/x').formData()));
  return out;
})()
