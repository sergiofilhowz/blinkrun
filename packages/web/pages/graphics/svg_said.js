// What a selection and `innerText` say of drawings.
(async () => {
const out={};const g=getSelection();const t=(h)=>{document.body.innerHTML=h;g.selectAllChildren(document.body);return [g.toString(),document.body.innerText]};
out.empty=t('<p>a</p><svg width=10 height=10></svg><p>b</p>');out.img=t('<p>a</p><img width=10 height=10 src="data:,"><p>b</p>');out.rect=t('<p>a</p><svg width=10 height=10><rect width=4 height=4 /></svg><p>b</p>');out.inline=t('a<svg width=10 height=10></svg>b');out.inlinet=t('a<svg width=10 height=10><text>q</text></svg>b');out.two=t('a<svg width=10 height=10><text>q</text><text>r</text></svg><svg><text>s</text></svg>b');out.block=t('a<svg style="display:block" width=10 height=10><text>q</text></svg>b');out.tspans=t('<svg><text>q <tspan>r</tspan> <a>s</a>  t </text></svg>');out.fo=t('<svg><foreignObject width=50 height=50><div>x</div>y</foreignObject></svg>');out.after=t('<svg><text>q</text></svg><p>b</p>');return out
})()
