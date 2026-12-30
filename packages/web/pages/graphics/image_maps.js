// `usemap`: what is under a point of an image with a map.
(async () => {
const out={};
document.body.style.margin='0';
const png=(()=>{const c=document.createElement('canvas');c.width=100;c.height=50;c.getContext('2d').fillRect(0,0,100,50);return c.toDataURL()})();
const box=document.createElement('div');document.body.append(box);
const at=(x,y)=>{const e=document.elementFromPoint(x,y);return e?(e.id||e.localName):null};
const set=async(html)=>{box.innerHTML=html;await Promise.all([...box.querySelectorAll('img')].map(i=>i.decode().catch(()=>{})));};
const img=(more='',style='')=>`<img id=i src="${png}" usemap="#m" style="display:block;position:absolute;left:20px;top:10px;${style}" ${more}>`;
const areas=async(name,html,points,more='',style='')=>{await set(img(more,style)+`<map name=m>${html}</map>`);out[name]=points.map(([x,y])=>at(x,y)).join(' ')};
const corner=[[19,9],[20,10],[30,20],[69,34],[70,35],[90,30],[119,59],[120,60]];
await areas('rect','<area id=a coords="0,0,50,25" href=x>',corner);
const edges=[[20,10],[70,10],[70,20],[69,10],[20,35],[30,35],[20,34],[69,35]];
await areas('edges','<area id=a coords="0,0,50,25">',edges);
await areas('edges wide border','<area id=a coords="0,0,100,50">',[[20,10],[24,20],[20,30],[127,20],[129,30],[60,12],[60,67],[128,68]],'','border:5px solid');
await areas('edges middle border','<area id=a coords="10,10,90,40">',[[20,10],[34,24],[35,25],[24,30],[125,30]],'','border:5px solid;padding:3px');
await areas('poly square','<area id=a shape=poly coords="0,0,50,0,50,25,0,25">',edges);
await areas('triangle edge','<area id=a shape=poly coords="0,0,50,0,0,50">',[[20,10],[45,35],[44,35],[45,34],[20,20],[30,10],[20,60],[70,10]]);
await areas('circle over','<area id=a shape=circle coords="50,25,20,3">',[[70,35]]);
await areas('floats','<area id=a coords="1e1,.5e1,+30,-3">',[[30,14],[31,12],[29,12],[49,14],[50,14],[51,14]]);
await areas('units','<area id=a coords="10px,5px,30px,20px">',[[31,16],[29,14],[49,29],[51,31]]);
await areas('minus','<area id=a coords="-10,-10,--30,20">',[[21,11],[49,20],[51,20]]);
await areas('image missing','<area id=a coords="0,0,50,25">',[[30,20]],'alt=x style2','width:60px;height:40px');
await areas('no href','<area id=a coords="0,0,50,25">',corner);
await areas('two','<area id=a coords="0,0,50,25"><area id=b coords="0,0,100,50">',corner);
await areas('default','<area id=a coords="0,0,50,25"><area id=b shape=default>',corner);
await areas('default first','<area id=b shape=default><area id=a coords="0,0,50,25">',corner);
await areas('circle','<area id=a shape=circle coords="50,25,20">',[[70,35],[89,35],[90,35],[91,35],[84,49],[85,50],[70,16],[70,15],[70,14]]);
await areas('circle bad','<area id=a shape=circle coords="50,25">',[[70,35]]);
await areas('circle zero','<area id=a shape=circle coords="50,25,0">',[[70,35]]);
await areas('circle neg','<area id=a shape=circle coords="50,25,-10">',[[70,35]]);
await areas('circle percent','<area id=a shape=circle coords="50,25,50%">',[[70,35],[94,35],[96,35]]);
await areas('poly','<area id=a shape=poly coords="0,0,100,0,50,50">',[[21,11],[70,30],[25,50],[70,58],[110,12],[112,40]]);
await areas('poly odd','<area id=a shape=poly coords="0,0,100,0,50,50,7">',[[21,11],[70,30],[25,50]]);
await areas('poly two','<area id=a shape=poly coords="0,0,100,50">',[[21,11],[70,35]]);
await areas('poly star','<area id=a shape=poly coords="50,0,80,50,0,20,100,20,20,50">',[[70,35],[70,20],[30,31],[45,45]]);
await areas('poly nested','<area id=a shape=poly coords="0,0,100,0,100,50,0,50,0,0,20,10,80,10,80,40,20,40,20,10">',[[22,12],[70,35],[41,21],[110,50]]);
await areas('polygon','<area id=a shape=polygon coords="0,0,100,0,50,50">',[[21,11],[70,30],[25,50]]);
await areas('circ','<area id=a shape=circ coords="50,25,20">',[[70,35],[91,35]]);
await areas('rectangle','<area id=a shape=rectangle coords="0,0,50,25">',corner);
await areas('unknown','<area id=a shape=foo coords="0,0,50,25">',corner);
await areas('RECT','<area id=a shape=RECT coords="0,0,50,25">',corner);
await areas('rect swapped','<area id=a coords="50,25,0,0">',corner);
await areas('rect three','<area id=a coords="0,0,50">',corner);
await areas('rect five','<area id=a coords="0,0,50,25,7">',corner);
await areas('no coords','<area id=a>',corner);
await areas('empty coords','<area id=a coords="">',corner);
await areas('words','<area id=a coords="a,b,50,25">',corner);
await areas('spaces','<area id=a coords=" 0 0  50;25 ">',corner);
await areas('points','<area id=a coords="0.5,0.5,49.5,24.5">',[[20,10],[21,11],[69,34],[70,35]]);
await areas('border','<area id=a coords="0,0,50,25">',[[20,10],[24,14],[25,15],[26,16],[74,39],[75,40],[76,40]],'','border:5px solid');
await areas('padding','<area id=a coords="0,0,50,25">',[[20,10],[24,14],[25,15],[26,16],[74,39],[75,40],[76,40]],'','padding:5px');
await areas('scaled','<area id=a coords="0,0,50,25">',[[20,10],[69,34],[71,36],[119,59],[130,70]],'','width:200px;height:100px');
await areas('transformed','<area id=a coords="0,0,50,25">',[[20,10],[69,34],[71,36],[119,59],[121,61]],'','transform:scale(2);transform-origin:0 0');
await areas('object fit','<area id=a coords="0,0,50,25">',[[21,11],[40,30],[69,34],[71,36]],'','width:50px;height:100px;object-fit:contain');
await areas('pointer-events none','<area id=a coords="0,0,50,25">',[[30,20]],'','pointer-events:none');
await areas('area pointer-events none','<area id=a coords="0,0,50,25" style="pointer-events:none">',[[30,20]]);
await areas('area hidden','<area id=a coords="0,0,50,25" style="display:none">',[[30,20]]);
await areas('area invisible','<area id=a coords="0,0,50,25" style="visibility:hidden">',[[30,20]]);
await areas('nested','<div><p><area id=a coords="0,0,50,25"></p></div>',[[30,20]]);
await areas('ismap','<area id=a coords="0,0,50,25">',[[30,20]],'ismap');
const spot=[[30,20]];
const names={'none':['m',''],'other':['#x','<map name=m><area id=a coords="0,0,50,25"></map>'],'id':['#m','<map id=m><area id=a coords="0,0,50,25"></map>'],'both':['#m','<map id=m><area id=a coords="0,0,50,25"></map><map name=m><area id=b coords="0,0,50,25"></map>'],'both2':['#m','<map name=m><area id=b coords="0,0,50,25"></map><map id=m><area id=a coords="0,0,50,25"></map>'],'case':['#M','<map name=m><area id=a coords="0,0,50,25"></map>'],'no hash':['m','<map name=m><area id=a coords="0,0,50,25"></map>'],'garbage':['x#m','<map name=m><area id=a coords="0,0,50,25"></map>'],'two hashes':['#m#m','<map name=m><area id=a coords="0,0,50,25"></map>'],'two hashes 2':['#m#m','<map name="m#m"><area id=a coords="0,0,50,25"></map>'],'empty':['#','<map name=""><area id=a coords="0,0,50,25"></map>'],'name#':['#m','<map name="#m"><area id=a coords="0,0,50,25"></map>'],'id#':['#m','<map id="#m"><area id=a coords="0,0,50,25"></map>'],'hash hash':['##m','<map name="#m"><area id=a coords="0,0,50,25"></map>'],'hash hash 2':['##m','<map name="##m"><area id=a coords="0,0,50,25"></map>'],'elsewhere':['#m','<div id=m></div><map name=m><area id=a coords="0,0,50,25"></map>'],'first empty':['#m','<map name=m></map><map name=m><area id=a coords="0,0,50,25"></map>'],'percent':['#%6d','<map name=m><area id=a coords="0,0,50,25"></map>']};
for(const[k,[use,html]]of Object.entries(names)){await set(img().replace('"#m"','"'+use+'"')+html);out['name '+k]=spot.map(([x,y])=>at(x,y)).join(' ')}
{await set(`<p style="margin:0">ab <img id=i src="${png}" usemap="#m" style="border:3px solid"> cd</p><map name=m><area id=a coords="0,0,50,25"></map>`);const r=box.querySelector('#i').getBoundingClientRect();out.inline=[[0,0],[4,4],[10,10],[52,27],[53,28],[60,30]].map(([x,y])=>at(r.x+x,r.y+y)).join(' ');
box.querySelector('p').style.transform='rotate(90deg)';const q=box.querySelector('#i').getBoundingClientRect();out.turned=[[2,2],[30,20],[40,20],[53,20],[53,60],[30,60],[20,20]].map(([x,y])=>at(q.x+x,q.y+y)).join(' ')}
{const host=document.createElement('div');host.id='host';host.style.cssText='position:absolute;left:0;top:0';const root=host.attachShadow({mode:'open'});root.innerHTML=`<img src="${png}" usemap="#m" style="display:block"><map name=m><area id=sa coords="0,0,50,25"></map>`;box.innerHTML='<map name=m><area id=a coords="0,0,50,25"></map>';box.append(host);await root.querySelector('img').decode();out.shadow=[at(5,5),root.elementFromPoint(5,5)?.id];}
{await set(`<img id=i src="/broken.png" usemap="#m" alt="some text" style="position:absolute;left:20px;top:10px;width:60px;height:40px"><map name=m><area id=a coords="0,0,50,25"></map>`);await new Promise(r=>setTimeout(r,60));out.broken=[at(30,20),at(75,45)]}
{await set(`<img id=i src="/broken.png" usemap="#m" alt="some text" style="position:absolute;left:20px;top:10px;"><map name=m><area id=a shape=default></map>`);await new Promise(r=>setTimeout(r,60));out.broken2=[at(25,15)]}
{await set(img()+'<map name=m><area id=a coords="0,0,50,25" href="#x"></map>');const m=box.querySelector('map');const o=[];const see=()=>o.push(at(30,20));see();m.name='n';see();m.name='m';see();m.remove();see();document.body.append(m);see();m.remove();box.querySelector('img').useMap='#q';see();out.changes=o}
{await set(img()+'<map name=m><area id=a coords="0,0,50,25"></map>');const i=box.querySelector('#i'),l=[];i.useMap='#m';box.onmousemove=e=>l.push([e.target.id,e.offsetX,e.offsetY]);out.quirk=[i.useMap,i.isMap]}
document.body.style.margin='0';
for(const [alt,a] of [['none',''],['empty','alt=""'],['text','alt="some text"'],['title','title=t']])for(const [size,s] of [['auto',''],['1px','height:1px'],['both','width:60px;height:40px'],['w','width:60px']])for(const [d,ds] of [['block','display:block'],['abs','position:absolute;left:0;top:0'],['inline','']]){
box.innerHTML='';scrollTo(0,0);box.innerHTML=`<img id=i src="/broken.png" usemap="#m" ${a} style="${s};${ds}"><map name=m><area id=a coords="0,0,50,25"></map>`;const i=box.firstChild;await new Promise(r=>{i.onerror=r});await new Promise(r=>setTimeout(r,5));const r=i.getBoundingClientRect();out[['failed',alt,size,d].join(' ')]=[r.width,r.height,at(r.x,r.y),at(r.x+3,r.y+3),at(r.x+8,r.y+8),at(r.x+30,r.y+15),at(r.x+40,r.y+30)]}
{await set(`<object id=o data="${png}" usemap="#m" style="position:absolute;left:20px;top:10px"></object><map name=m><area id=a coords="0,0,50,25"></map>`);await new Promise(r=>setTimeout(r,100));out.object=at(30,20);
await set(`<input type=image id=o src="${png}" usemap="#m" style="position:absolute;left:20px;top:10px"><map name=m><area id=a coords="0,0,50,25"></map>`);await new Promise(r=>setTimeout(r,100));out.input=at(30,20);}
{await set(img()+'<map name=m><area id=a coords="0,0,50,25" href="#hit"><area id=b coords="50,0,100,25"></map>');out.all=document.elementsFromPoint(30,20).map(e=>e.id||e.localName);
const a=box.querySelector('#a');const r=a.getBoundingClientRect();out.rects=[r.x,r.y,r.width,r.height,a.getClientRects().length,a.offsetWidth,a.offsetHeight,a.offsetLeft,a.clientWidth,getComputedStyle(a).display,a.checkVisibility?.()];
const log=[];for(const e of[a,box.querySelector('#i'),box])for(const k of['click','mousedown','mouseover'])e.addEventListener(k,ev=>log.push([k,ev.target.id,ev.currentTarget.id,ev.offsetX,ev.offsetY]));a.click();out.click=log;out.hash=location.hash;
out.dom=[a.shape,a.coords,a.href.endsWith('#hit'),a.tabIndex,box.querySelector('#b').tabIndex,box.querySelector('map').areas.length];
a.focus();out.focus=document.activeElement.id;box.querySelector('#i').remove();document.activeElement.blur();a.focus();out.focus2=document.activeElement.id||document.activeElement.localName;}
return out
})()
