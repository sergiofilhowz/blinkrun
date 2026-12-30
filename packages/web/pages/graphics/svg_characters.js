// The characters of SVG texts.
(async () => {
const out={};const f=v=>typeof v==='number'?Math.round(v*1e4)/1e4:v;const pt=p=>[f(p.x),f(p.y)];const rc=r=>[f(r.x),f(r.y),f(r.width),f(r.height)];
const tr=(fn)=>{try{return fn()}catch(e){return e.name+': '+e.message}};
document.body.innerHTML=`<svg id=s width=400 height=300 style="font:20px Geist, Inter, sans-serif">
<text id=a x=10 y=50>Hello</text>
<text id=b x="10 40 80" y=80 rotate="0 30">AVA fi</text>
<text id=c x=10 y=120>one <tspan id=c2 dy=5>two</tspan> three</text>
<text id=d x=10 y=150 textLength=200>stretch</text>
<text id=e x=200 y=180 text-anchor=middle>mid 😀x</text>
<text id=g x=10 y=210>  sp   ace  </text>
<text id=h></text><text id=i style="display:none">none</text>
<text id=j x=10 y=240 textLength=100 lengthAdjust=spacingAndGlyphs>glyphs</text>
</svg>`;
for(const el of document.querySelectorAll('text,tspan')){const n=tr(()=>el.getNumberOfChars());const o=out[el.id]={n,len:tr(()=>f(el.getComputedTextLength())),box:tr(()=>rc(el.getBBox())),chars:[]};
 for(let i=0;i<Math.min(n,9);i++)o.chars.push([tr(()=>pt(el.getStartPositionOfChar(i))),tr(()=>pt(el.getEndPositionOfChar(i))),tr(()=>rc(el.getExtentOfChar(i))),tr(()=>f(el.getRotationOfChar(i))),tr(()=>f(el.getSubStringLength(i,1)))])}
const a=document.getElementById('a');
out.sub=[[0,2],[1,3],[0,99],[4,1],[5,1],[9,1],[0,0],[-1,1]].map(([x,y])=>tr(()=>f(a.getSubStringLength(x,y))));
out.bad=[tr(()=>a.getStartPositionOfChar(5)),tr(()=>a.getEndPositionOfChar(5)),tr(()=>a.getExtentOfChar(9)),tr(()=>a.getRotationOfChar(9)),tr(()=>a.getStartPositionOfChar()),tr(()=>h.getSubStringLength(0,1))];
const p=s.createSVGPoint();out.at=[[12,45],[30,45],[58,45],[0,0],[12,33],[12,53]].map(([x,y])=>{p.x=x;p.y=y;return tr(()=>a.getCharNumAtPosition(p))});
out.at2=tr(()=>a.getCharNumAtPosition({x:12,y:45}));
tr(()=>a.selectSubString(1,2));out.sel=getSelection().toString();out.sel2=tr(()=>a.selectSubString(5,2));out.kind=[String(a.getStartPositionOfChar(0)),String(a.getExtentOfChar(0)),a.getExtentOfChar(0) instanceof SVGRect];
return out;
})()
