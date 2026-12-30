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
  await ask(async () => ((await fetch('data:text/html;charset=utf-8;a=b,x')).headers.get('content-type')));
  await ask(async () => ((await fetch('data:text/html;a=b;charset=UTF-8,x')).headers.get('content-type')));
  await ask(async () => ((await fetch('data:TEXT/html;charset="x y",x')).headers.get('content-type')));
  await ask(async () => ((await fetch('data:;charset=utf-8,x')).headers.get('content-type')));
  await ask(async () => ((await fetch('data:;base64,eA==')).headers.get('content-type')));
  await ask(async () => ((await fetch('data:image/png;base64,eA==')).headers.get('content-type')));
  await ask(async () => {const u=URL.createObjectURL(new Blob(['abc'])); const r=await fetch(u,{headers:{range:'bytes=5-'}}); return r.status});
  await ask(async () => {const u=URL.createObjectURL(new Blob(['abc'])); const r=await fetch(u,{headers:{range:'bytes=-2'}}); return [r.status,r.statusText,await r.text(),[...r.headers]]});
  await ask(async () => {const u=URL.createObjectURL(new Blob(['abc'])); const r=await fetch(u,{headers:{range:'q'}}); return [r.status]});
  await ask(async () => {const u=URL.createObjectURL(new Blob(['abc'])); const r=await fetch(u,{method:'HEAD'}); return [r.status,await r.text(),[...r.headers]]});
  await ask(async () => {const u=URL.createObjectURL(new Blob(['abc'])); const r=await fetch(u+'#x'); return [r.status,r.url===u,r.url===u+'#x']});
  await ask(async () => {const x=new XMLHttpRequest(); x.open('GET','data:,abc'); const l=[]; for(const t of ['readystatechange','loadstart','progress','load','loadend','error','abort','timeout']) x.addEventListener(t,e=>l.push(t+x.readyState+':'+(e.loaded??'')+'/'+(e.total??'')+(e.lengthComputable??''))); x.send(); l.push('sent'); await new Promise(r=>x.addEventListener('loadend',()=>setTimeout(r))); return l.concat([x.status,x.statusText,x.responseURL,x.getAllResponseHeaders(),x.response])});
  await ask(async () => {const x=new XMLHttpRequest(); x.open('GET','http://localhost:5200/zz'); const l=[]; for(const t of ['readystatechange','loadstart','progress','load','loadend','error','abort','timeout']) x.addEventListener(t,e=>l.push(t+x.readyState+':'+(e.loaded??'')+'/'+(e.total??'')+(e.lengthComputable??''))); x.send(); l.push('sent'); await new Promise(r=>x.addEventListener('loadend',()=>setTimeout(r))); return l.concat([x.status,x.statusText,x.responseURL,x.getAllResponseHeaders(),x.response])});
  await ask(async () => {const x=new XMLHttpRequest(); x.open('POST','http://localhost:5200/zz'); const l=[]; for(const t of ['readystatechange','loadstart','progress','load','loadend','error','abort','timeout']) {x.addEventListener(t,e=>l.push(t+x.readyState)); x.upload.addEventListener(t,e=>l.push('up'+t+x.readyState+':'+e.loaded+'/'+e.total+e.lengthComputable))} x.send('abc'); l.push('sent'); x.abort(); l.push('aborted'); await new Promise(r=>setTimeout(r,50)); return l.concat([x.status,x.readyState])});
  await ask(async () => {const x=new XMLHttpRequest(); x.open('POST','http://localhost:5200/zz'); const l=[]; for(const t of ['readystatechange','loadstart','progress','load','loadend','error','abort','timeout']) {x.addEventListener(t,e=>l.push(t+x.readyState)); x.upload.addEventListener(t,e=>l.push('up'+t+x.readyState+':'+e.loaded+'/'+e.total+e.lengthComputable))} x.send('abc'); l.push('sent'); await new Promise(r=>setTimeout(r,50)); return l.concat([x.status,x.readyState])});
  await ask(async () => {const x=new XMLHttpRequest(); return [x.readyState,x.timeout,x.withCredentials,String(x.upload),x.upload===x.upload,x.responseURL,x.status,x.statusText,x.responseType,x.response,x.responseText,x.responseXML,x.getAllResponseHeaders(),x.getResponseHeader('a')]});
  await ask(async () => {const x=new XMLHttpRequest(); x.send()});
  await ask(async () => {const x=new XMLHttpRequest(); x.setRequestHeader('a','b')});
  await ask(async () => {const x=new XMLHttpRequest(); x.open('a b','/x')});
  await ask(async () => {const x=new XMLHttpRequest(); x.open('TRACE','/x')});
  await ask(async () => {const x=new XMLHttpRequest(); x.open('GET','http://')});
  await ask(async () => {const x=new XMLHttpRequest(); x.open('GET')});
  await ask(async () => {const x=new XMLHttpRequest(); x.open('GET','/x'); x.setRequestHeader('a b','c')});
  await ask(async () => {const x=new XMLHttpRequest(); x.open('GET','/x'); x.setRequestHeader('a','c\n')});
  await ask(async () => {const x=new XMLHttpRequest(); x.open('GET','/x'); x.setRequestHeader('cookie','c')});
  await ask(async () => {const x=new XMLHttpRequest(); x.open('GET','/x'); x.send(); x.send()});
  await ask(async () => {const x=new XMLHttpRequest(); x.open('GET','/x'); x.send(); x.setRequestHeader('a','b')});
  await ask(async () => {const x=new XMLHttpRequest(); x.open('GET','/x'); x.send(); x.withCredentials=true});
  await ask(async () => {const x=new XMLHttpRequest(); x.open('GET','/x',false); x.send()});
  await ask(async () => {const x=new XMLHttpRequest(); x.open('GET','data:,abc',false); x.send(); return [x.status,x.responseText,x.readyState]});
  await ask(async () => {const x=new XMLHttpRequest(); x.open('GET','/x',false); x.timeout=5});
  await ask(async () => {const x=new XMLHttpRequest(); x.open('GET','/x',false); x.responseType='json'});
  await ask(async () => {const x=new XMLHttpRequest(); x.responseType='json'; x.open('GET','/x',false)});
  await ask(async () => {const x=new XMLHttpRequest(); x.responseType='foo'; return x.responseType});
  await ask(async () => {const x=new XMLHttpRequest(); x.responseType='json'; return x.responseText});
  await ask(async () => {const x=new XMLHttpRequest(); x.responseType='json'; return x.responseXML});
  await ask(async () => {const x=new XMLHttpRequest(); x.open('GET','data:,abc'); x.send(); await new Promise(r=>x.onload=r); x.responseType='json'});
  await ask(async () => {const x=new XMLHttpRequest(); x.open('GET','data:,abc'); x.send(); await new Promise(r=>x.onload=r); x.overrideMimeType('a')});
  await ask(async () => {const g=async(t,u)=>{const x=new XMLHttpRequest(); x.open('GET',u); x.responseType=t; x.send(); await new Promise(r=>x.onload=r); return x.response}; const b=await g('blob','data:text/html;charset=utf-8,abc'); return [b.type,b.size,(await g('arraybuffer','data:,abc')).byteLength,await g('json','data:,abc'),await g('json','data:,{"a":1}'),String(await g('document','data:text/html,<p>a')),String(await g('document','data:text/xml,<p>a</p>')),String(await g('document','data:text/plain,<p>a')),(await g('blob','data:,')).size]});
  await ask(async () => {const x=new XMLHttpRequest(); x.open('GET','data:,abc'); x.send(); await new Promise(r=>x.onload=r); const a=x.response; x.abort(); return [a,x.readyState,x.status,x.response]});
  await ask(async () => {const x=new XMLHttpRequest(); x.open('GET','data:text/xml,<a/>'); x.send(); await new Promise(r=>x.onload=r); return [String(x.responseXML),x.responseText]});
  await ask(async () => {const x=new XMLHttpRequest(); x.open('GET','data:text/html,<a/>'); x.send(); await new Promise(r=>x.onload=r); return [String(x.responseXML),x.responseText]});
  await ask(async () => {const x=new XMLHttpRequest(); x.open('GET','data:text/html;charset=latin1,%e9'); x.overrideMimeType('text/plain;charset=utf-8'); x.send(); await new Promise(r=>x.onload=r); return [x.responseText.charCodeAt(0),x.getResponseHeader('content-type')]});
  await ask(async () => {const x=new XMLHttpRequest(); x.open('GET','data:,'+'a'.repeat(300000)); const l=[]; x.onprogress=e=>l.push(e.loaded+'/'+e.total); x.onreadystatechange=()=>l.push(x.readyState); x.send(); await new Promise(r=>x.onloadend=r); return l});
  await ask(async () => {const u=URL.createObjectURL(new Blob(['a'.repeat(300000)])); const x=new XMLHttpRequest(); x.open('GET',u); const l=[]; x.onprogress=e=>l.push(e.loaded+'/'+e.total); x.onreadystatechange=()=>l.push(x.readyState); x.send(); await new Promise(r=>x.onloadend=r); return l.concat([x.getAllResponseHeaders()])});
  return out;
})()
