(async()=>{const out={};
// What comes before the `load` of a document, and what after it: the events of players, their tracks, and `document.fonts.ready`.
const page=(name,body,script='')=>new Promise(done=>{
  const heard=e=>{if(e.data[0]!==name)return;removeEventListener('message',heard);out[name]=e.data[1].join(', ');frame.remove();done()};
  addEventListener('message',heard);
  const frame=document.createElement('iframe');frame.style='width:400px;height:200px';
  frame.srcdoc=`<script>
    const log=[];
    for(const kind of ['error','loadstart','loadedmetadata','loadeddata','canplay','canplaythrough','load'])addEventListener(kind,e=>{if(e.target.localName&&e.target.localName!=='script')log.push(kind+' '+e.target.localName+(e.target.id&&' '+e.target.id))},true);
    addEventListener('load',()=>{log.push('load');setTimeout(()=>parent.postMessage(['${name}',log],'*'),300)});
    ${script}
  <\/script><body>${body}`;
  document.body.append(frame)});
await page('a video','<video src=/v.webm></video>');
await page('a video of which only the head is asked for','<video src=/v.webm preload=metadata></video>');
await page('a video that waits','<video src=/v.webm preload=none></video>');
await page('an audio','<audio src=/a.wav></audio>');
await page('a video that is not there','<video src=/none.webm></video>');
await page('a video that is none','<video src=/junk.webm></video>');
await page('a source that is not there','<video><source id=a src=/none.webm></video>');
await page('two that are not there','<video><source id=a src=/none.webm><source id=b src=/none2.webm></video>');
await page('the second is there','<video><source id=a src=/none.webm><source id=b src=/v.webm></video>');
await page('a video of a script','','{const v=document.createElement("video");v.onerror=()=>log.push("its error");v.src="/none.webm"}');
await page('ready without a face','<p>x','document.fonts.ready.then(()=>log.push("ready"))');
await page('ready without a face, with a picture','<img src=/card.png>','document.fonts.ready.then(()=>log.push("ready"))');
await page('ready without a face, with a sheet','<link rel=stylesheet href=/snapshots.css>','document.fonts.ready.then(()=>log.push("ready"))');
await page('ready asked for by load','<p>x','addEventListener("load",()=>{document.fonts.ready.then(()=>log.push("ready"));const c=new MessageChannel();c.port1.onmessage=()=>log.push("message");c.port2.postMessage(0)})');
await page('a face that is wanted after load, though nobody measures','<style>@font-face{font-family:A;src:url(/b1.ttf)}.a{font-family:A}</style><p id=p>AB','document.fonts.onloadingdone=e=>log.push("came "+e.fontfaces.length);document.fonts.ready.then(()=>log.push("ready"));addEventListener("load",()=>setTimeout(()=>p.className="a",50))');
// A worker has faces but no text that could need them, and is ready only when one came.
const ready=(name,code)=>new Promise(done=>{const w=new Worker(URL.createObjectURL(new Blob(['const F="url('+location.origin+'/b1.ttf)";const say=x=>postMessage(x);setTimeout(()=>say("not in 700 ms"),700);'+code])));w.onmessage=e=>{out['ready in a worker: '+name]=e.data;w.terminate();done()}});
await ready('nothing','fonts.ready.then(()=>say("ready"))');
await ready('a face that nobody loads','fonts.add(new FontFace("A",F));fonts.ready.then(()=>say("ready"))');
await ready('a face that loads','const f=new FontFace("A",F);fonts.add(f);f.load();fonts.ready.then(()=>say("ready "+f.status))');
await ready('asked for after it loaded','const f=new FontFace("A",F);fonts.add(f);f.load().then(()=>setTimeout(()=>fonts.ready.then(()=>say("ready "+f.status)),100))');
await ready('a face that loads but is no member','const f=new FontFace("A",F);f.load();fonts.ready.then(()=>say("ready "+f.status))');
await ready('fonts.load()','fonts.add(new FontFace("A",F));fonts.load("10px A").then(()=>fonts.ready).then(()=>say("ready"))');
const worker=new Worker(URL.createObjectURL(new Blob(['const f=new FontFace("A","url('+location.origin+'/b1.ttf)");fonts.add(f);setTimeout(async()=>{const before=f.status;await f.load();postMessage(before+" "+f.status+" "+fonts.size)},100)'])));
out['a face in a worker']=await new Promise(done=>{worker.onmessage=e=>done(e.data);worker.onerror=e=>done('error '+e.message)});
worker.terminate();
// A player goes on when its default track is there; whether the film or the track is there first is chance.
const player=async(name,tracks)=>{const v=document.createElement('video'),log=[];v.innerHTML=tracks;for(const kind of ['loadeddata','canplay'])v.addEventListener(kind,()=>log.push(kind+' '+v.readyState));for(const t of v.children)for(const kind of ['load','error'])t.addEventListener(kind,()=>log.push(kind+' '+v.readyState));v.src='/v.webm';document.body.append(v);await new Promise(done=>v.oncanplaythrough=done);await new Promise(done=>setTimeout(done,100));out[name]=(/default/.test(tracks)?log.filter(x=>!/^loadeddata/.test(x)).map(x=>x.replace(/ .*/,'')):log).join(', ');v.remove()};
await player('no track','');
await player('a track that nobody wants','<track src=/t.vtt>');
await player('a default track','<track default src=/t.vtt>');
await player('a default track that is not there','<track default src=/none.vtt>');
await player('a default track without an address','<track default>');
return out})()
