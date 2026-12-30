// A large document through JSON, and what is wrong with a text.
let seed=11; const rnd=()=>(seed=(seed*1103515245+12345)&0x7fffffff)/0x7fffffff;
const words='lorem ipsum dolor sit amet Olá ação "quoted" back\\slash tab\t new\nline 日本 😀 \u2028 \u0007 é \ud800 end'.split(' ');
const text=()=>Array.from({length:1+rnd()*8|0},()=>words[rnd()*words.length|0]).join(' ');
const block=(d)=>({id:'b'+(rnd()*1e9|0).toString(36),flavour:['affine:paragraph','affine:list','affine:image'][rnd()*3|0],version:1,props:{type:'text',text:{'$blocksuite:internal:text$':true,delta:[{insert:text(),attributes:rnd()<0.3?{bold:true}:undefined}]},checked:rnd()<0.5,order:rnd()*1e3,n:rnd()<0.1?null:-rnd(),created:new Date(1e12+rnd()*1e11|0),big:rnd()*1e25,small:rnd()*1e-9},children:d>0?Array.from({length:rnd()*5|0},()=>block(d-1)):[]});
const doc={type:'page',meta:{title:text(),tags:[1,'2',true,null,undefined,()=>1,NaN,Infinity,-0]},blocks:Array.from({length:300},()=>block(4))};
const hash=(t)=>{let h=0;for(let i=0;i<t.length;i++)h=(h*31+t.charCodeAt(i))|0;return h};
const a=JSON.stringify(doc); print(a.length+' '+hash(a)); const p=JSON.parse(a); const b=JSON.stringify(p); print(a===b); const c=JSON.stringify(p,null,2); print(c.length+' '+hash(c)); print(JSON.stringify(JSON.parse(c))===a); print(hash(JSON.stringify(p,null,'\t'))+' '+hash(JSON.stringify(p,['type','blocks','id','children'],1))+' '+hash(JSON.stringify(p,(k,v)=>typeof v==='number'?Math.round(v):v)));
let n=0; JSON.parse(a,function(k,v){n++;return v}); print(n); print(a.slice(0,700));
for (const s of ['{','{"a":1,}','[1,2','nul','{"a" 1}','"\t"','01','1.','[1 2]','{"a":1}x','','undefined','\u00a0{}','"\\x"','{a:1}',"{'a':1}",'[,]','-','1e','"abc','{"__proto__":1,"a":{"__proto__":null}}','[1e400,-0,1E5,0.1e-5]','"\\ud83d\\ude00\\u00e9"',' [ 1 , 2 ] ','{"b":1,"a":2,"1":3,"0":4,"b":5}']) { try { print(JSON.stringify(JSON.parse(s))) } catch(e) { print(e.name+': '+e.message) } }
const long='{"k":"'+'x'.repeat(60)+'", bad}'; try{JSON.parse(long)}catch(e){print(e.message)} try{JSON.parse('[\n1,\n2,\n]')}catch(e){print(e.message)}
print(JSON.stringify({d:new Date(NaN),m:new Map([[1,2]]),s:new Set([1]),r:/x/g,e:new Error('x'),f(){},[Symbol()]:1,u:undefined,b:Object(false),n:Object(3),t:Object('s'),ty:new Uint8Array(3),nested:{toJSON(k){return 'J'+k}}}));
try{JSON.stringify({a:1n})}catch(e){print(e.message)} print(JSON.stringify('\u2028\ud800\udc00\udc00"\\\b\f\n\r\t\x7f')); print(JSON.rawJSON('1.10').rawJSON+JSON.stringify({a:JSON.rawJSON('1.10')})+JSON.isRawJSON({}));
