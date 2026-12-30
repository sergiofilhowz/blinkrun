({
    // What a size decides is known at the first question, and has a box.
    first: (() => {
        document.head.innerHTML = `<style>.box { container-type: inline-size } .w { display: none } p { margin: 0 }
            @container (min-width: 700px) { .w { display: block; width: 25cqw } }</style>`;
        document.body.innerHTML = `<div class=box id=box><p>A</p><p class=w id=c>Creator</p></div>`;
        const c = document.getElementById("c");
        return [getComputedStyle(c).display, c.getBoundingClientRect().height > 0, c.offsetWidth === Math.round(box.clientWidth / 4)];
    })(),
    // And follows the container.
    narrow: (() => {
        const c = document.getElementById("c");
        const seen = [];
        for (const width of ["500px", "1000px", "699px", "700px", "800px"]) {
            document.getElementById("box").style.width = width;
            seen.push(getComputedStyle(c).display, getComputedStyle(c).width, c.offsetWidth);
        }
        return seen;
    })(),
    // One in the other: the outer's answer changes the size of the inner one.
    nested: (() => {
        document.head.innerHTML = `<style>.o, .i { container-type: inline-size } .o { width: 600px } .i { width: 100px }
            @container (min-width: 500px) { .i { width: 300px } } @container (min-width: 200px) { .t { color: rgb(1, 2, 3) } }</style>`;
        document.body.innerHTML = `<div class=o id=o><div class=i id=i><p class=t id=t>x</p></div></div>`;
        const first = [getComputedStyle(t).color, i.offsetWidth];
        o.style.width = "400px";
        return [...first, i.offsetWidth, getComputedStyle(t).color];
    })(),
    // An element that comes later.
    later: (() => {
        i.insertAdjacentHTML("beforeend", "<b class=t id=b>y</b>");
        o.style.width = "";
        return [getComputedStyle(b).color, b.matches(".t")];
    })(),
    // Transitions begin from what the size said.
    checks: (() => {
        i.style.display = "none";
        return [i.checkVisibility(), t.checkVisibility(), getComputedStyle(t).color];
    })(),
})
