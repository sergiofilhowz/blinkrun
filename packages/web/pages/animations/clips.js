{
    // Shapes between two states, written with one to four sides, with and without corners.
    ...Object.fromEntries([
        ["one", "inset(30%)", "inset(40%)"],
        ["sides", "inset(10px)", "inset(20px 30px 40px 50px)"],
        ["three", "inset(1px 2px 3px)", "inset(3px 2px)"],
        ["corners", "inset(10px round 4px)", "inset(20px round 8px 12px / 2px)"],
        ["to corners", "inset(10px)", "inset(20px round 8px)"],
        ["circle", "circle(10px at 0px 0px)", "circle(30px at 10px 50%)"],
        ["circle words", "circle(closest-side)", "circle(farthest-side)"],
        ["ellipse", "ellipse(10px 20px)", "ellipse(30px 40px at right)"],
        ["polygon", "polygon(0px 0px, 10px 0px, 0px 10px)", "polygon(10px 10px, 20px 0px, 0px 30px)"],
        ["polygons apart", "polygon(0px 0px, 10px 0px, 0px 10px)", "polygon(0px 0px, 10px 0px)"],
        ["rect", "rect(1px 2px 3px 4px)", "rect(3px 4px 5px 6px)"],
        ["xywh", "xywh(1px 2px 3px 4px)", "inset(10px)"],
        ["shapes apart", "circle(10px)", "inset(10px)"],
        ["none", "none", "inset(10px)"],
        ["box", "inset(10px) padding-box", "inset(20px) padding-box"],
    ].map(([name, from, to]) => {
        const box = document.createElement("div");
        box.style.cssText = "width: 100px; height: 100px";
        document.body.append(box);
        const motion = box.animate({ clipPath: [from, to] }, 1000);
        motion.pause();
        const seen = [0, 250, 500, 999].map((at) => { motion.currentTime = at; return getComputedStyle(box).clipPath; });
        return [name, seen];
    })),
}
