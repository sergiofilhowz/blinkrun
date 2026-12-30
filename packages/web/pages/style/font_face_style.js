(async()=>{
const out=[];const st=document.createElement('style');document.head.append(st);
const T=[`src: url("foo.ttf")`,`src: url(foo.ttf) format("woff2"), local(A B)`,`font-weight: 100 900`,`font-weight: lighter`,`font-weight: auto`,`font-style: oblique 10deg 20deg`,`font-stretch: 75% 125%`,`font-display: swap`,`unicode-range: U+0-FF, U+4??`,`size-adjust: 110%`,`ascent-override: normal`,`font-feature-settings: "liga"`,`font-variation-settings: "wght" 400`,`color: red`,`font-family: serif`,`font-family: "A B"`,`font-family: A B`,`font-weight: calc(100 + 200)`,`src: url(a.woff2)format('woff2')tech(variations)`,`font-family: a !important`,`FONT-FAMILY: x; Src: URL(y)`];
for(const t of T){st.textContent='@font-face {'+t+'}';const r=st.sheet.cssRules[0];out.push([t,r.cssText,r.style.cssText,r.style.length,r.style[0],r.style.getPropertyValue(t.split(':')[0].toLowerCase()),r.style.src,r.style.fontWeight])}
st.textContent='@font-face{}';const s=st.sheet.cssRules[0].style;
const set=(p,v)=>{let e='';try{s.setProperty(p,v)}catch(x){e=x.name}out.push(['set',p,v,e,s.cssText])};
set('font-family','x');set('src','url(a)');set('font-weight','100 900');set('font-weight','bolder');set('unicode-range','U+20');set('src','');
try{s.fontWeight='300';out.push(s.cssText)}catch(x){out.push(x.name)}
try{s.src='url(q)';out.push(s.cssText);s.unicodeRange='U+7?';out.push(s.cssText);s.cssText='font-family:z;src:local(q)';out.push(s.cssText);out.push(s.removeProperty('src'),s.cssText)}catch(x){out.push(x.name)}
out.push(Object.prototype.toString.call(s),'src' in s,'unicodeRange' in s,'ascentOverride' in s,'src' in document.body.style, s.parentRule===st.sheet.cssRules[0]);
return Object.fromEntries(out.map((x,i)=>[i,JSON.stringify(x)]))
})()
