// What a selection over texts of drawings says.
(async () => {
const out={};document.body.innerHTML='<p>be</p><svg id=s><text id=a x=1 y=20>Hel  <tspan>lo</tspan></text><text id=b x=1 y=40>\n two </text><g><title>tt</title><text y=60>three</text></g><text style="display:none">no</text></svg><p>af</p>';const g=getSelection();
const say=(...x)=>{g.setBaseAndExtent(...x);return g.toString()};
out.part=say(a.firstChild,1,a.firstChild,3);out.inner=say(a,0,a,2);out.two=say(a,0,b,1);out.all=say(document.body,0,document.body,3);out.from=say(a.firstChild,2,b.firstChild,4);out.inText=[s.textContent,document.body.innerText,a.innerText];return out
})()
