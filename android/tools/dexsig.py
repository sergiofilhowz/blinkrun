"""dexsig.py JAR CLASS-REGEX [MEMBER-REGEX]: the fields and methods of classes in a dex or jar, hidden ones too."""
import struct,sys,zipfile,re
def uleb(b,o):
    r=s=0
    while True:
        x=b[o]; o+=1; r|=(x&127)<<s; s+=7
        if x<128: return r,o
def dexes(p):
    if p.endswith('.dex'): yield open(p,'rb').read(); return
    z=zipfile.ZipFile(p)
    for n in z.namelist():
        if re.match(r'classes\d*\.dex$',n): yield z.read(n)
P={'V':'void','Z':'boolean','B':'byte','S':'short','C':'char','I':'int','J':'long','F':'float','D':'double'}
def j(t):
    a=0
    while t[a]=='[': a+=1
    t=t[a:]; return (P.get(t) or t[1:-1].replace('/','.'))+'[]'*a
ACC=[(1,'public'),(2,'private'),(4,'protected'),(8,'static'),(16,'final'),(0x100,'native'),(0x400,'abstract')]
cre=re.compile(sys.argv[2]); mre=re.compile(sys.argv[3]) if len(sys.argv)>3 else None
for b in dexes(sys.argv[1]):
    h=struct.unpack('<20I',b[32:112]); ns,so,nt,to,np,po,nf,fo,nm,mo,nc,co=h[6:18]
    def S(i):
        o=struct.unpack_from('<I',b,so+4*i)[0]; n,o=uleb(b,o); e=b.index(0,o); return b[o:e].decode('utf8','replace')
    T=lambda i:S(struct.unpack_from('<I',b,to+4*i)[0])
    def proto(i):
        _,r,p=struct.unpack_from('<III',b,po+12*i); a=[]
        if p:
            n=struct.unpack_from('<I',b,p)[0]; a=[j(T(x)) for x in struct.unpack_from(f'<{n}H',b,p+4)]
        return j(T(r)),a
    for i in range(nc):
        c,acc,sup,itf,src,ann,data,sv=struct.unpack_from('<8I',b,co+32*i); name=j(T(c))
        if not cre.fullmatch(name): continue
        print(f'\n{name} extends {j(T(sup)) if sup!=0xffffffff else None}')
        if not data: continue
        o=data; cnt=[]
        for _ in range(4): v,o=uleb(b,o); cnt.append(v)
        for k in range(2):
            idx=0
            for _ in range(cnt[k]):
                d,o=uleb(b,o); a,o=uleb(b,o); idx+=d; _,t,n=struct.unpack_from('<HHI',b,fo+8*idx)
                l=f"  {' '.join(w for f,w in ACC if a&f)} {j(T(t))} {S(n)}"
                if not mre or mre.search(l): print(l)
        for k in range(2,4):
            idx=0
            for _ in range(cnt[k]):
                d,o=uleb(b,o); a,o=uleb(b,o); _,o=uleb(b,o); idx+=d; _,pi,n=struct.unpack_from('<HHI',b,mo+8*idx); r,ar=proto(pi)
                l=f"  {' '.join(w for f,w in ACC if a&f)} {r} {S(n)}({', '.join(ar)})"
                if not mre or mre.search(l): print(l)
