// Promises of `decode()` when the image changes meanwhile.
(async () => {
const out={};
const png=(w)=>{const c=document.createElement('canvas');c.width=w;c.height=5;return c.toDataURL()};const A=png(3),B=png(4);
const bl=async(w)=>{const c=document.createElement('canvas');c.width=w;c.height=5;return URL.createObjectURL(await new Promise(r=>c.toBlob(r)))};const C=await bl(6),D=await bl(7);
const run=async(name,first,f)=>{const i=new Image();const log=[];i.src=first;await new Promise(r=>i.onload=r);i.onload=()=>log.push('load');const d=(p,n)=>p.then(v=>log.push(n+' ok '+i.naturalWidth),x=>log.push(n+' '+x.name+' '+i.naturalWidth));
f(i,d,log);queueMicrotask(()=>log.push('micro'));await new Promise(r=>setTimeout(r,80));out[name]=log};
await run('plain',A,(i,d)=>d(i.decode(),'a'));
await run('two',A,(i,d)=>{d(i.decode(),'a');d(i.decode(),'b')});
await run('then other',A,(i,d)=>{d(i.decode(),'a');i.src=B});
await run('then the same',A,(i,d,log)=>{i.onload=null;d(i.decode(),'a');i.src=A});
await run('later',C,(i,d)=>{d(i.decode(),'a');i.src=D;d(i.decode(),'b')});
await run('micro',A,(i,d,log)=>{d(i.decode(),'a');Promise.resolve().then(()=>0).then(()=>{i.src=B;log.push('set')})});
await run('none',A,(i,d)=>{d(i.decode(),'a');i.removeAttribute('src')});
await run('empty',A,(i,d)=>{d(i.decode(),'a');i.src=''});
await run('sizes',A,(i,d,log)=>{i.onload=null;d(i.decode(),'a');i.sizes='5px'});
return out
})()
