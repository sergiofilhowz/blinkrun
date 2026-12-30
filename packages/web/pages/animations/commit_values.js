(async () => {
  // What `commitStyles` writes in the middle of two values, and what `getComputedStyle` says of the same.
  const o = {};
  const box = document.createElement('div');
  box.style.cssText = 'position: relative; width: 400px; height: 300px';
  document.body.append(box);
  // The last digits come of steps in 32 bits.
  const near = (text) => text.replace(/-?\d+\.\d+(?:e-\d+)?/g, (x) => (Math.abs(x) < 2 ? (+x).toFixed(3) : (+x).toFixed(2)).replace(/^-(0\.0+)$/, '$1'));
  const T = (name, frames) => {
    const d = document.createElement('div');
    d.style.position = 'absolute';
    box.append(d);
    const a = d.animate(frames, 100);
    a.pause();
    a.currentTime = 50;
    const shown = Object.keys(frames).map((key) => getComputedStyle(d)[key]);
    a.commitStyles();
    d.style.position = '';
    o[name] = [...d.style].map((key) => `${key}: ${d.style.getPropertyValue(key)}`).sort().join('; ') + ' | ' + shown.join();
    if (name.startsWith('col')) o[name] = near(o[name]);
  };
  T('col',{backgroundColor:['oklch(0.5 0.1 50)','blue']});
  T('col2',{backgroundColor:['oklab(0.5 0.1 0.05)','blue']});
  T('col3',{color:['color(srgb 1 0 0)','blue']});
T('w',{width:['0%','33%'],height:['0%','33%'],minWidth:['0%','33%']});
  T('m',{marginTop:['0%','33%'],paddingLeft:['0%','33%'],top:['0%','33%'],left:['0px','3.3px'],right:['0%','33%']});
T('o',{transformOrigin:['0% 0%','33% 33%'],perspectiveOrigin:['0% 0%','33% 33%'],translate:['0% 0%','33% 33%'],scale:['1','2'],rotate:['0deg','90deg']});
T('g',{gridTemplateColumns:['0px 1px','10px 30px'],inset:['0px','10%'],lineHeight:['1','2'],fontSize:['1em','2em'],borderRadius:['0%','50%'],maxHeight:['0%','10%'],flexBasis:['0%','10%']});
  for (const p of [['translateX(0)','translateX(10px)'],
    ['translateY(0)','translateY(10%)'],
    ['translateZ(0)','translateZ(10px)'],
    ['translate(1px)','translate(10px, 5px)'],
    ['translate(1px)','translate(10px)'],
    ['translate3d(0,0,0)','translate3d(1px,2px,3px)'],
    ['translateX(1px)','translateY(3px)'],
    ['translate(1px,1px)','translateX(3px)'],
    ['scaleX(1)','scaleX(2)'],
    ['scale(1)','scale(2)'],
    ['scale(1,2)','scale(2)'],
    ['scaleX(2)','scale(3)'],
    ['scale3d(1,1,1)','scale3d(2,3,4)'],
    ['scale(2)','scaleZ(2)'],
    ['rotate(0)','rotate(90deg)'],
    ['rotateX(0)','rotateX(90deg)'],
    ['rotateZ(0)','rotateZ(90deg)'],
    ['rotate(0)','rotateZ(90deg)'],
    ['rotate3d(1,1,0,0deg)','rotate3d(1,1,0,90deg)'],
    ['rotateX(10deg)','rotateY(90deg)'],
    ['skewX(0)','skewX(10deg)'],
    ['skew(0)','skew(10deg)'],
    ['skew(0deg,1deg)','skew(10deg,3deg)'],
    ['skewX(4deg)','skew(10deg)'],
    ['perspective(100px)','perspective(200px)'],
    ['matrix(1,0,0,1,0,0)','matrix(2,0,0,2,10,10)'],
    ['none','rotateY(20deg) skewY(4deg)'],
    ['translateX(1px) rotate(10deg)','translateX(3px)'],
    ['translateX(1px) rotate(10deg)','rotate(20deg) translateX(3px)'],
    ['none','matrix3d(1,0,0,0,0,1,0,0,0,0,1,0,5,5,5,1)'],
    ['none','perspective(10px)']]) T(p.join(' > '), { transform: p });
  return o;
})()
