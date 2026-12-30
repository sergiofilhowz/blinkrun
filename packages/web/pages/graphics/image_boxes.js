(async()=>{const out={};
const png=(w,h)=>{const c=document.createElement('canvas');c.width=w;c.height=h;return c.toDataURL()};
const svg=(a,b='')=>'data:image/svg+xml,'+encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" '+a+'>'+b+'</svg>');
const box=e=>{const r=e.getBoundingClientRect();return [r.width,r.height]};
const load=async(src,style='',more={})=>{const i=new Image();for(const k in more)i.setAttribute(k,more[k]);i.setAttribute('style',style);document.body.append(i);i.src=src;await new Promise(q=>{i.onload=i.onerror=q});return i};
const t=async(n,f)=>{try{out[n]=JSON.stringify(await f())}catch(e){out[n]=e.name+': '+e.message}};
const P=png(40,20);
const say=i=>[...box(i),i.naturalWidth,i.naturalHeight,i.width,i.height,i.complete];
const sources={png:P,
 'svg 30 20':svg('width="30" height="20"'),'svg box':svg('viewBox="0 0 40 20"'),'svg tall box':svg('viewBox="0 0 20 80"'),'svg bare':svg(''),
 'svg width':svg('width="50"'),'svg height':svg('height="50"'),'svg width box':svg('width="50" viewBox="0 0 40 20"'),'svg height box':svg('height="50" viewBox="0 0 40 20"'),
 'svg percent':svg('width="100%" height="100%" viewBox="0 0 40 20"'),'svg percent bare':svg('width="100%" height="50%"'),'svg part':svg('width="30.5" height="20.25"'),
 'svg units':svg('width="1in" height="10pt"'),'svg em':svg('width="2em" height="1rem"'),'svg zero':svg('width="0" height="20"'),'svg none':svg('width="30" height="20" preserveAspectRatio="none"'),
 'svg box none':svg('viewBox="0 0 40 20" preserveAspectRatio="none"'),'svg small box':svg('viewBox="0 0 0.4 0.2"'),'svg big box':svg('viewBox="0 0 4000000 1000000"'),'svg negative':svg('width="-3" height="20"')};
const styles={plain:'',width:'width:80px',height:'height:30px','max':'max-width:10px','block auto':'display:block;width:auto;height:auto','percent':'width:50%;height:auto','abs':'position:absolute;left:0;right:0','min':'min-width:100px;min-height:100px','flex':'display:block;aspect-ratio:1/2;width:20px','both':'width:7px;height:9px'};
for(const s in sources)for(const y in styles)await t(s+', '+y,async()=>{const i=await load(sources[s],styles[y]);const r=say(i);i.remove();return r});
await t('attributes',async()=>{const r=[];for(const more of [{width:10},{height:10},{width:10,height:10},{width:'50%'},{width:0},{width:'x'},{width:10,height:10,border:2}]){const i=await load(P,'',more);r.push(say(i));i.remove()}return r});
await t('attributes ratio',async()=>{const i=new Image();i.width=100;i.height=50;i.style.cssText='width:40px;height:auto';document.body.append(i);const r=[box(i)];i.src=png(10,10);await i.decode();r.push(box(i));i.remove();return r});
await t('before and after',async()=>{const i=new Image();document.body.append(i);const r=[box(i),i.complete];i.src='/none.png?1';r.push(box(i),i.complete);await new Promise(q=>i.onerror=q);r.push(box(i),i.complete,i.naturalWidth);i.alt='some words';r.push(box(i)[0]>0,box(i)[1]>0);i.src=P;r.push(box(i));await i.decode();r.push(box(i));i.removeAttribute('src');r.push(box(i),i.complete);i.remove();return r});
await t('another source',async()=>{const i=await load(P);const r=[box(i)];i.src=png(5,6);r.push(box(i),i.complete);await i.decode();r.push(box(i));i.src=P;r.push(box(i),i.complete);i.remove();return r});
await t('density',async()=>{const i=new Image();i.srcset=P+' 2x';document.body.append(i);await i.decode();const r=say(i);i.srcset=P+' 80w';i.sizes='160px';await i.decode();r.push(say(i));i.remove();return r});
await t('picture',async()=>{const p=document.createElement('picture');p.innerHTML='<source media="(min-width:10000px)" srcset="/none.png"><source type="image/nope" srcset="/none.png"><source width=30 height=60 srcset="'+P+'"><img src="/none.png">';document.body.append(p);const i=p.lastChild;await i.decode();const r=say(i);p.remove();return r});
await t('outside',async()=>{const i=await load(P,'width:33px');i.remove();return [i.width,i.height,i.x,i.y]});
await t('hidden',async()=>{const i=await load(P,'display:none;width:33px');const r=[i.width,i.height,i.x,i.y];i.remove();return r});
await t('place',async()=>{const i=await load(P,'position:absolute;left:10.6px;top:7.4px;border:3px solid;padding:2px');const r=[i.x,i.y,i.width,i.height];i.remove();return r});
await t('input',async()=>{const i=document.createElement('input');i.type='image';i.src=P;document.body.append(i);const r=[box(i)];await new Promise(q=>i.onload=q);r.push(box(i),i.width,i.height);i.remove();return r});
await t('setters',()=>{const i=new Image(5,6);const r=[i.outerHTML];i.width=-1;i.height=4294967295;i.loading='LAZY';i.decoding='sync';i.fetchPriority='nope';i.referrerPolicy='no-referrer';i.crossOrigin='x';i.isMap=true;i.useMap='#a';i.alt='q';r.push(i.outerHTML,i.width,i.height,i.loading,i.decoding,i.fetchPriority,i.referrerPolicy,i.crossOrigin);i.crossOrigin=null;r.push(i.crossOrigin,i.hasAttribute('crossorigin'));return r});
await t('flex item',async()=>{const d=document.createElement('div');d.style.cssText='display:flex;width:300px;height:100px';document.body.append(d);const i=new Image();i.src=P;d.append(i);const j=new Image();j.src=svg('viewBox="0 0 40 20"');j.style.height='auto';d.append(j);await i.decode();await j.decode();const r=[box(i),box(j)];d.remove();return r});
return out})()
