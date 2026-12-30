// Images choose again when the window changes: pictures that come later.
(async () => {
const out={};
const png=async(w,h)=>{const c=document.createElement('canvas');c.width=w;c.height=h;return URL.createObjectURL(await new Promise(r=>c.toBlob(r)))};
const A=await png(100,10),B=await png(200,20),C=await png(400,40),X=URL.createObjectURL(new Blob(['x'],{type:'image/png'})),Y='data:image/png,x';
const name={[A]:'A',[B]:'B',[C]:'C',[X]:'X',[Y]:'Y'};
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

const state="who(i.currentSrc)+' '+i.naturalWidth+i.complete+' '+Math.round(i.getBoundingClientRect().width)";
const watchAll=`addEventListener('resize',()=>say('resize '+${state}))`;
await go('b_w_up',`<img id=i srcset="${A} 100w, ${B} 200w, ${C} 800w" sizes="(min-width:500px) 400px, 50px">`,300,600,300);
await go('b_same',`<img id=i srcset="${A} 100w" sizes="100vw">`,watchAll,100,600);
const two=(m,b,a)=>`<picture><source media="(min-width:500px)" srcset="${b}"><img id=i src="${a}"></picture>`;
await go('b_broken',two(0,X,A),watchAll,600,300,600);
await go('b_from_broken',two(0,B,X),watchAll,600,300);
await go('d_broken',two(0,Y,A),watchAll,600,300);
await go('d_broken_attr',two(0,Y,A),600,'i.previousSibling.media="(min-width:9000px)"','i.previousSibling.media=""');
await go('b_broken_attr',two(0,X,A),600,'i.previousSibling.media="(min-width:9000px)"','i.previousSibling.media=""');
await go('made',``,`window.i=new Image();i.id='i';watch(i);i.sizes='100vw';i.srcset="${A} 100w, ${B} 200w, ${C} 800w"`,50,`say(${state})`,600,`say(${state})`,'document.body.append(i)',300,'i.remove()',50,`say(${state})`);
await go('made_picture',``,`window.p=document.createElement('picture');p.innerHTML='<source media="(min-width:500px)" srcset="${C}"><img id=i src="${A}">';window.i=p.lastChild;watch(i)`,600,`say(${state})`,300,`say(${state})`);
await go('lazy',`<div style="height:9000px"></div>`+two(0,C,A).replace('<img','<img loading=lazy'),`say(${state})`,600,`say(${state})`,'scrollTo(0,9e9)',300,'scrollTo(0,0)',600);
await go('decode',pic(),`addEventListener('resize',()=>{const d=i.decode();requestAnimationFrame(()=>i.decode().then(()=>say('decoded '+who(i.currentSrc)),x=>say('no '+x)));d.then(()=>say('first '+who(i.currentSrc)),x=>say('first no '+x))})`,600);
await go('hidden',`<div style="display:none">${pic()}</div>`,600,100);
return out
})()
