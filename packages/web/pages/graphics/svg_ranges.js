// The rects of ranges in the texts of drawings.
(async () => {
const out={};document.body.innerHTML='<svg id=s width=400 height=300 viewBox="0 0 200 100" style="font:20px Geist, Inter, sans-serif"><text id=t x=10 y=90>Hi <tspan id=n dy=-5>you</tspan></text><text id=r x="10 40" y=30 rotate=20>AVa</text></svg>';
const S=(v)=>[v.x,v.y,v.width,v.height].map(n=>Math.round(n*1e3)/1e3);const t=document.getElementById('t'),n=document.getElementById('n'),r=document.getElementById('r');
const go=(a,i,b,j)=>{const q=document.createRange();q.setStart(a,i);q.setEnd(b,j);return [S(q.getBoundingClientRect()),[...q.getClientRects()].map(S)]};
out.h=go(t.firstChild,0,t.firstChild,1);out.all=go(t.firstChild,0,t.firstChild,3);out.over=go(t.firstChild,1,n.firstChild,2);out.el=go(t,0,t,2);out.around=go(document.getElementById('s'),0,document.getElementById('s'),1);out.caret=go(t.firstChild,1,t.firstChild,1);out.turned=go(r.firstChild,0,r.firstChild,3);out.turned1=go(r.firstChild,1,r.firstChild,2);out.tn=S(n.getBoundingClientRect());return out
})()
