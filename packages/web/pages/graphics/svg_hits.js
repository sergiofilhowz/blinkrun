// All elements that a point of a drawing has, from the top down; `foreignObject` among them, whose contents are HTML.
(() => {
    const out = {};
    const ask = (name, page, points) => {
        document.body.innerHTML = page;
        for (const [x, y] of points) {
            out[`${name} ${x},${y}`] = document.elementsFromPoint(x, y).map((e) => e.id || e.localName).join(" ");
        }
    };
    ask("shapes", `<style>*{margin:0}</style>
        <svg id=s width=300 height=200>
        <g id=g>
        <rect id=a width=60 height=60 />
        <circle id=c cx=30 cy=30 r=20 />
        </g>
        <rect id=b x=20 y=20 width=100 height=20 />
        <g id=g2 pointer-events=bounding-box>
        <rect id=e x=100 y=0 width=10 height=10 />
        <rect id=e2 x=140 y=40 width=10 height=10 />
        </g>
        <text id=t x=150 y=20 font-size=20>Hi <tspan id=n>there</tspan>
        </text>
        <rect id=r x=150 y=5 width=100 height=8 />
        <use id=u href="#a" x=200 y=100 />
        <rect id=q x=210 y=110 width=20 height=20 />
        <svg id=in x=100 y=100 width=50 height=50>
        <rect id=ir width=80 height=80 />
        <rect id=ir2 width=30 height=30 />
        </svg>
        <image id=im x=0 y=100 width=50 height=50 />
        <rect id=z x=10 y=110 width=10 height=10 />
        </svg>`, [[30,30], [5,5], [50,30], [105,5], [120,30], [160,10], [200,10], [215,115], [110,110], [140,140], [170,110], [15,115], [205,105]]);
    ask("html", `<style>*{margin:0}</style>
        <svg id=s width=300 height=200>
        <rect id=under x=0 y=0 width=60 height=60 />
        <foreignObject id=f x=0 y=0 width=100 height=100>
        <div id=d style="height:80px;background:#eee">
        <button id=b style="width:40px;height:30px">B</button> text</div>
        </foreignObject>
        <rect id=over x=30 y=0 width=30 height=100 />
        <g id=g transform="translate(150 0) scale(.5)">
        <foreignObject id=f2 width=100 height=100>
        <p id=p>para</p>
        <svg id=in width=50 height=50>
        <circle id=c cx=25 cy=25 r=20 />
        </svg>
        </foreignObject>
        </g>
        <foreignObject id=f3 x=220 y=0 width=50 height=50 pointer-events=none>
        <div id=d3 style="height:20px">
        </div>
        </foreignObject>
        </svg>
        <p id=after style="position:absolute;left:0;top:50px;width:20px;height:20px">
        </p>`, [[10,10], [45,10], [45,45], [70,20], [70,90], [10,55], [10,95], [160,5], [160,20], [165,24], [170,45], [195,45], [230,10], [230,40], [290,10], [45,90], [25,75]]);
    return out;
})()
