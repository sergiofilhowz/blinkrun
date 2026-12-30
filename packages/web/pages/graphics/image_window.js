// Images choose again when the window changes: pictures within their address, which are there at once.
(async () => {
const out={};
const png=(w,h)=>{const c=document.createElement('canvas');c.width=w;c.height=h;return c.toDataURL()};
const A=png(100,10),B=png(200,20),C=png(400,40);
const name={[A]:'A',[B]:'B',[C]:'C'};
const inner=`<body style="margin:0"><script>
const n=${JSON.stringify(name)};const log=[];const who=(s)=>s===''?'none':n[s]||(s.startsWith('blob')?'blob':s);
const say=(x)=>log.push(x);
const watch=(e)=>{for(const k of ['load','error'])e.addEventListener(k,()=>say(e.id+' '+k+' '+who(e.currentSrc)+' '+e.naturalWidth));};
addEventListener('message',async(m)=>{if(m.data.run){try{await (0,eval)('(async()=>{'+m.data.run+'})()')}catch(x){say('threw '+x)}}
 await new Promise(r=>setTimeout(r,60));parent.postMessage({log:log.splice(0),now:[...document.images].map(i=>i.id+'='+who(i.currentSrc)+' '+i.naturalWidth+' '+i.width+' '+i.complete)},'*')});
<\/script>`;
const go=async(name,html,...steps)=>{
  const f=document.createElement('iframe');f.style='width:300px;height:200px;border:0';f.srcdoc=inner+html+'<script>for(const i of document.images)watch(i)<\/script>';
  document.body.append(f);await new Promise(r=>f.onload=r);
  const seen=[];const ask=(run)=>new Promise(r=>{addEventListener('message',(m)=>r(m.data),{once:true});f.contentWindow.postMessage({run},'*')});
  await ask('');
  for(const s of steps){if(typeof s==='number'){f.style.width=s+'px';await new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r)));seen.push(await ask(''))}else seen.push(await ask(s))}
  out[name]=seen.map(s=>[s.log.join(', '),s.now.join(', ')]);f.remove()};
const pic=(m)=>`<picture><source media="(min-width:500px)" srcset="${C}"><source media="(min-width:250px)" srcset="${B}"><img id=i src="${A}"></picture>`;
await go('picture',pic(),600,300,100,600);
await go('w',`<img id=i srcset="${A} 100w, ${B} 200w, ${C} 400w" sizes="100vw">`,100,300,600,100);
await go('sizes',`<img id=i srcset="${A} 100w, ${B} 200w, ${C} 400w" sizes="(min-width:500px) 400px, 100px">`,600,300,600);
await go('density',`<img id=i srcset="${A} 1x, ${B} 2x">`,600,100);
await go('plain',`<img id=i src="${A}">`,600,100);
await go('onlysrc',`<picture><source media="(min-width:500px)" srcset="${C}"><img id=i></picture>`,600,300,600);
await go('gone',`<picture><source media="(min-width:500px)" srcset="${C}"><img id=i src="${A}"></picture>`,'window.k=document.querySelector("#i");k.parentNode.remove();watch(k)',600,'say("gone "+who(k.currentSrc)+k.naturalWidth)','document.body.append(k)','say(who(k.currentSrc))');
await go('made',``,`window.k=new Image();k.id='k';watch(k);k.sizes='100vw';k.srcset="${A} 100w, ${B} 200w, ${C} 400w"`,100,'say(who(k.currentSrc))',600,'say(who(k.currentSrc))');
await go('broken',`<picture><source media="(min-width:500px)" srcset="data:image/png,x"><img id=i src="${A}"></picture>`,600,300,600);
await go('from_broken',`<picture><source media="(min-width:500px)" srcset="${B}"><img id=i src="data:image/png,x"></picture>`,600,300);
await go('when',pic(),`addEventListener('resize',()=>{say('resize '+who(i.currentSrc)+' '+i.naturalWidth+i.complete);requestAnimationFrame(()=>{say('raf '+who(i.currentSrc)+' '+i.naturalWidth+i.complete);setTimeout(()=>say('timer '+who(i.currentSrc)+' '+i.naturalWidth))});Promise.resolve().then(()=>say('micro '+who(i.currentSrc)))});matchMedia('(min-width:500px)').onchange=()=>say('mm '+who(i.currentSrc)+' '+i.naturalWidth)`,600);
await go('decode',pic(),`addEventListener('resize',()=>{requestAnimationFrame(()=>i.decode().then(()=>say('decoded '+who(i.currentSrc)),x=>say('no '+x)))})`,600);
await go('attr',`<picture><source id=s media="(min-width:500px)" srcset="${C}"><img id=i src="${A}"></picture>`,'s.media="(min-width:200px)"',100,300);
await go('lazy',`<div style="height:9000px"></div><picture><source media="(min-width:500px)" srcset="${C}"><img id=i loading=lazy src="${A}"></picture>`,600,'scrollTo(0,9e9)',300);
await go('same',`<img id=i srcset="${A} 100w, ${A} 200w" sizes="100vw">`,100,300,'say(i.width)');
return out
})()
