// Pictures of extreme densities.
(async () => {
const out={};const png=(w,h)=>{const c=document.createElement('canvas');c.width=w;c.height=h;return c.toDataURL()};const A=png(256,256);
const go=async(n,html)=>{const d=document.createElement('div');d.innerHTML=html;document.body.append(d);await new Promise(r=>setTimeout(r,60));const i=d.querySelector('img');const r=i.getBoundingClientRect();out[n]=[i.width,i.height,i.naturalWidth,i.naturalHeight,r.width,r.height,i.complete,getComputedStyle(i).width];d.remove()};
await go('10000x',`<img srcset="${A} 10000x">`);await go('0px',`<img srcset="${A} 256w" sizes="0px">`);await go('1000x',`<img srcset="${A} 1000x">`);await go('0.1x',`<img srcset="${A} 0.1x">`);{const i=new Image();i.srcset=A+' 0x';await new Promise(r=>i.onload=r);out['0x']=[i.naturalWidth,i.naturalHeight]}
await go('0px alt',`<img alt=hello srcset="${A} 256w" sizes="0px">`);await go('0px w',`<img width=20 srcset="${A} 256w" sizes="0px">`);await go('10000x h',`<img height=20 srcset="${A} 10000x">`);
return out
})()
