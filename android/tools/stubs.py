"""Writes a jar of class files without code from dex files, so that javac sees the whole hidden API of an Android build.
usage: stubs.py out.jar in.jar..."""
import re, struct, sys, zipfile

def uleb(b, o):
    r = s = 0
    while True:
        x = b[o]; o += 1; r |= (x & 127) << s; s += 7
        if x < 128: return r, o

def dexes(path):
    z = zipfile.ZipFile(path)
    for n in z.namelist():
        if re.match(r'classes\d*\.dex$', n): yield z.read(n)

class Pool:
    def __init__(self): self.items, self.index = [], {}
    def add(self, key, data):
        if key not in self.index: self.items.append(data); self.index[key] = len(self.items)
        return self.index[key]
    def utf8(self, raw): return self.add(('u', raw), b'\x01' + struct.pack('>H', len(raw)) + raw)
    def cls(self, raw): return self.add(('c', raw), b'\x07' + struct.pack('>H', self.utf8(raw)))

out = zipfile.ZipFile(sys.argv[1], 'w', zipfile.ZIP_DEFLATED, compresslevel=1)
classes = {}
for path in sys.argv[2:]:
    for b in dexes(path):
        h = struct.unpack('<20I', b[32:112]); ns, so, nt, to, np, po, nf, fo, nm, mo, nc, co = h[6:18]
        def S(i):
            o = struct.unpack_from('<I', b, so + 4 * i)[0]; _, o = uleb(b, o); return b[o:b.index(0, o)]
        T = lambda i: S(struct.unpack_from('<I', b, to + 4 * i)[0])
        def types(p): return [T(x) for x in struct.unpack_from('<%dH' % struct.unpack_from('<I', b, p)[0], b, p + 4)] if p else []
        for i in range(nc):
            c, acc, sup, itf, _, ann, data, _ = struct.unpack_from('<8I', b, co + 32 * i); name = T(c)[1:-1]
            if name.startswith((b'java/', b'javax/', b'sun/')) or name in classes: continue
            fields, methods = [], []
            if data:
                o = data; cnt = []
                for _ in range(4): v, o = uleb(b, o); cnt.append(v)
                for k in range(2):
                    idx = 0
                    for _ in range(cnt[k]):
                        d, o = uleb(b, o); a, o = uleb(b, o); idx += d; _, t, n = struct.unpack_from('<HHI', b, fo + 8 * idx)
                        fields.append((a & 0xffff, S(n), T(t)))
                for k in range(2):
                    idx = 0
                    for _ in range(cnt[2 + k]):
                        d, o = uleb(b, o); a, o = uleb(b, o); _, o = uleb(b, o); idx += d
                        _, pi, n = struct.unpack_from('<HHI', b, mo + 8 * idx); _, r, p = struct.unpack_from('<III', b, po + 12 * pi)
                        methods.append((a & 0xffff, S(n), b'(' + b''.join(types(p)) + b')' + T(r)))
            flags = None
            if ann:     # dalvik.annotation.InnerClass holds the flags that the source gave a nested class
                n_set = struct.unpack_from('<I', b, ann)[0]
                if n_set:
                    for e in struct.unpack_from('<%dI' % struct.unpack_from('<I', b, n_set)[0], b, n_set + 4):
                        t, q = uleb(b, e + 1); size, q = uleb(b, q)
                        if T(t) != b'Ldalvik/annotation/InnerClass;': continue
                        for _ in range(size):
                            key, q = uleb(b, q); head = b[q]; q += 1; kind, arg = head & 31, head >> 5
                            if kind in (0x1e, 0x1f): continue
                            v = int.from_bytes(b[q:q + arg + 1], 'little'); q += arg + 1
                            if S(key) == b'accessFlags': flags = v
            classes[name] = (acc & 0xffff, T(sup)[1:-1] if sup != 0xffffffff else b'java/lang/Object', [x[1:-1] for x in types(itf)], fields, methods, flags)

def public(a): return a
nested = {}
for n in classes:
    if b'$' in n and classes[n][5] is not None:
        outer = n[:n.rindex(b'$')]
        if outer in classes and not n[n.rindex(b'$') + 1:][:1].isdigit(): nested.setdefault(outer, []).append(n)
for n, (acc, sup, itf, fields, methods, flags) in classes.items():
    p = Pool(); body = struct.pack('>HHHH', public(acc) & ~0x10 | (0 if acc & 0x200 else 0x20), p.cls(n), p.cls(sup), len(itf)) + b''.join(struct.pack('>H', p.cls(x)) for x in itf)
    fields = [f for f in fields if not f[0] & 0x1000]; methods = [m for m in methods if not m[0] & 0x1040 and m[1] != b'<clinit>']
    body += struct.pack('>H', len(fields)) + b''.join(struct.pack('>HHHH', public(a) & ~0x10 & 0xdf, p.utf8(x), p.utf8(t), 0) for a, x, t in fields)
    body += struct.pack('>H', len(methods))
    for a, x, t in methods:
        a = (public(a) & ~0x10) & 0x5ff
        if not a & 0x400: a |= 0x100
        body += struct.pack('>HHHH', a, p.utf8(x), p.utf8(t), 0)
    entries = []
    chain = [n] + nested.get(n, [])
    o = n
    while b'$' in o and o in classes and classes[o][5] is not None: chain.append(o); o = o[:o.rindex(b'$')]
    for x in dict.fromkeys(chain):
        if b'$' in x and x in classes and classes[x][5] is not None and x[:x.rindex(b'$')] in classes and not x[x.rindex(b'$') + 1:][:1].isdigit():
            entries.append(struct.pack('>HHHH', p.cls(x), p.cls(x[:x.rindex(b'$')]), p.utf8(x[x.rindex(b'$') + 1:]), public(classes[x][5]) & ~0x10 & 0xffff))
    if entries: body += struct.pack('>HHIH', 1, p.utf8(b'InnerClasses'), 2 + 8 * len(entries), len(entries)) + b''.join(entries)
    else: body += b'\0\0'
    out.writestr(n.decode() + '.class', struct.pack('>IHHH', 0xCAFEBABE, 0, 61, len(p.items) + 1) + b''.join(p.items) + body)
print(len(classes), 'classes')
