(async()=>{const out={};
// When `document.fonts.ready` settles for who asks while the document is read: after a layout said which faces the text needs.
const page=(name,rules,body,script)=>new Promise(done=>{
  const heard=e=>{if(e.data[0]!==name)return;removeEventListener('message',heard);out[name]=JSON.stringify(e.data[1]);frame.remove();done()};
  addEventListener('message',heard);
  const frame=document.createElement('iframe');frame.style='width:400px;height:200px';
  frame.srcdoc=`<style>span{font-size:20px}${rules}</style><body>${body}<script>
    const log=[],faces=()=>[...document.fonts].map(f=>f.family+' '+f.status).join();
    const wide=()=>[...document.querySelectorAll('span')].map(s=>s.offsetWidth).join();
    const tell=w=>log.push(w+': '+faces()+' '+wide());
    const text=(family,t)=>{const s=document.createElement('span');s.style.fontFamily=family;s.textContent=t;document.body.append(s)};
    const end=()=>parent.postMessage(['${name}',log],'*');
    ${script}
  <\/script>`;
  document.body.append(frame)});
const A='@font-face{font-family:A;src:url(/b1.ttf)}',B='@font-face{font-family:B;src:url(/b2.ttf)}';
await page('asked before anything was laid out',A+B,'<span style="font-family:A">AB</span>','document.fonts.ready.then(()=>{tell("ready");end()})');
await page('text that comes with DOMContentLoaded',A+B,'','document.fonts.ready.then(()=>{tell("ready");end()});document.addEventListener("DOMContentLoaded",()=>text("B","AB"))');
await page('a face that nobody uses',A,'<span>AB</span>','document.fonts.ready.then(()=>{log.push("ready "+faces());end()})');
await page('a face that is not there','@font-face{font-family:A;src:url(/none.ttf)}','<span style="font-family:A">AB</span>','document.fonts.ready.then(()=>{log.push("ready "+faces());end()})');
await page('two faces of one family',A+'@font-face{font-family:A;font-weight:700;src:url(/b2.ttf)}','<span style="font-family:A">AB</span><b><span style="font-family:A">AB</span></b>','document.fonts.ready.then(()=>{tell("ready");end()})');
await page('text after the page was ready',A+B,'<span style="font-family:A">AB</span>','onload=()=>document.fonts.ready.then(()=>{tell("ready");text("B","AB");const p=document.fonts.ready;log.push(faces());p.then(()=>{tell("again");end()})})');
return out})()
