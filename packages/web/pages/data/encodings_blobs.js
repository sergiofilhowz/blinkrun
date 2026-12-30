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
  await ask(async () => (new TextDecoder('latin1').encoding));
  await ask(async () => (new TextDecoder().decode(new Uint8Array([0xef,0xbb,0xbf,0x41]))));
  await ask(async () => (new TextDecoder('utf-8',{ignoreBOM:true}).decode(new Uint8Array([0xef,0xbb,0xbf,0x41])).length));
  await ask(async () => (new TextDecoder(null).encoding));
  await ask(async () => (new TextDecoder(undefined).encoding));
  await ask(async () => (new TextDecoder('replacement').encoding));
  await ask(async () => (new TextDecoder('utf-8', 5)));
  await ask(async () => {const d=new TextDecoder('utf-8',{fatal:true}); let a=d.decode(new Uint8Array([0xe2,0x82]),{stream:true}); try{a+=d.decode()}catch(e){a+=e.message} return a+'|'+d.decode(new Uint8Array([65]))});
  await ask(async () => (new TextDecoder().decode('x')));
  await ask(async () => (new TextDecoder().decode({})));
  await ask(async () => (new TextDecoder().decode(new ArrayBuffer(3))));
  await ask(async () => (new TextDecoder().decode(undefined,{stream:true})));
  await ask(async () => {const b=new ArrayBuffer(4); structuredClone(b,{transfer:[b]}); return new TextDecoder().decode(b)});
  await ask(async () => (new TextEncoder().encode('é\ud800x')));
  await ask(async () => (new TextEncoder().encode(null).length));
  await ask(async () => (new TextEncoder().encodeInto('é€x', new Uint8Array(4))));
  await ask(async () => (new TextEncoder().encodeInto('é€x', new Uint16Array(4))));
  await ask(async () => (new TextEncoder().encodeInto('x')));
  await ask(async () => (Object.getOwnPropertyNames(new TextEncoder().encodeInto('é€x', new Uint8Array(4)))));
  await ask(async () => (btoa('\u0100')));
  await ask(async () => (btoa()));
  await ask(async () => (atob('YQ')));
  await ask(async () => (atob('Y Q = =')));
  await ask(async () => (atob('YQ=')));
  await ask(async () => (atob('Y')));
  await ask(async () => (atob(null)));
  await ask(async () => (btoa('é')));
  await ask(async () => (queueMicrotask()));
  await ask(async () => (queueMicrotask({})));
  await ask(async () => {const r=new FileReader(); try{r.readAsText(1)}catch(e){return e.message}});
  await ask(async () => {const r=new FileReader(); try{r.readAsText()}catch(e){return e.message}});
  await ask(async () => {const r=new FileReader(); return [r.readyState,r.result,r.error,r.EMPTY,FileReader.DONE]});
  await ask(async () => {const r=new FileReader(); const l=[]; for(const t of ['loadstart','progress','load','loadend','abort','error']) r.addEventListener(t,e=>l.push(t+r.readyState+(r.result===null?'n':typeof r.result)+e.loaded+'/'+e.total+e.lengthComputable)); r.readAsText(new Blob(['abc'])); await new Promise(x=>r.onloadend=x); return l});
  await ask(async () => {const r=new FileReader(); const l=[]; for(const t of ['loadstart','progress','load','loadend','abort','error']) r.addEventListener(t,e=>l.push(t+r.readyState+(r.result===null?'n':typeof r.result))); r.readAsText(new Blob(['abc'])); r.abort(); l.push('after'); await new Promise(x=>setTimeout(x,50)); return l.concat([r.readyState, r.error])});
  await ask(async () => {const r=new FileReader(); const l=[]; for(const t of ['loadstart','progress','load','loadend','abort','error']) r.addEventListener(t,e=>{l.push(t); if(t=='load'&&l.length<5) r.readAsText(new Blob(['abc']))}); r.readAsText(new Blob([''])); await new Promise(x=>setTimeout(x,50)); return l});
  await ask(async () => {const r=new FileReader(); const l=[]; for(const t of ['loadstart','progress','load','loadend','abort','error']) r.addEventListener(t,e=>{l.push(t); if(t=='loadstart') r.abort()}); r.readAsText(new Blob(['x'])); await new Promise(x=>setTimeout(x,50)); return l.concat([r.readyState,r.result])});
  await ask(async () => {const r=new FileReader(); r.abort(); return [r.readyState,r.result]});
  await ask(async () => {const r=new FileReader(); r.readAsDataURL(new Blob([''],{type:'text/plain'})); await new Promise(x=>r.onload=x); return r.result});
  await ask(async () => {const r=new FileReader(); r.readAsDataURL(new Blob(['a'],{type:'text/plain'})); await new Promise(x=>r.onload=x); return r.result});
  await ask(async () => {const r=new FileReader(); r.readAsBinaryString(new Blob(['é'])); await new Promise(x=>r.onload=x); return r.result.length});
  await ask(async () => {const r=new FileReader(); r.readAsText(new Blob(['é']),'nope'); await new Promise(x=>r.onload=x); return r.result.length});
  return out;
})()
