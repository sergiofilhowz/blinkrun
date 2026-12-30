// What an IntersectionObserver sees of the elements of drawings, which have no boxes.
(async () => {
    const out = {};
    document.body.innerHTML = `<div id=w style="width:100px;height:80px;overflow:hidden"><svg id=s width=300 height=300
        viewBox="0 0 300 300" style="display:block"><g id=g><rect id=r width=200 height=40 /></g><rect id=out x=150 width=50 height=50 />
        <circle id=c cx=100 cy=80 r=20 /><g id=empty></g><path id=none d=""/><rect id=hidden width=10 height=10 display=none />
        </svg></div><svg id=v width=50 height=50 style="overflow:visible"><rect id=vr x=40 width=40 height=20 /></svg><svg
        id=h width=50 height=50><rect id=hr x=40 width=40 height=20 /></svg><svg id=p width=50 height=50
        style="padding:20px"><rect id=pr x=-10 width=80 height=20 /></svg>`;
    const look = (names, root) => new Promise((done) => {
        const observer = new IntersectionObserver((entries) => {
            for (const e of entries) {
                const [b, i] = [e.boundingClientRect, e.intersectionRect]
                    .map((r) => [r.x, r.y, r.width, r.height].map((v) => +v.toFixed(2)).join(" "));
                out[(root ? "in w " : "") + e.target.id] = `${e.isIntersecting} ${e.intersectionRatio.toFixed(3)} | ${b} | ${i}`;
            }
            done();
        }, { root });
        for (const name of names) observer.observe(document.getElementById(name));
    });
    await look([...document.querySelectorAll("[id]")].map((e) => e.id), null);
    await look(["r", "c", "vr"], document.getElementById("w"));
    return out;
})()
