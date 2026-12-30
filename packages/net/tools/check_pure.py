#!/usr/bin/env python3
"""URL globs against Playwright's own code (Node), and `data:` addresses, forms and the names of downloads against Chromium (docker):
`kova build && tools/check_pure.py [-v]`."""
import base64, itertools, json, pathlib, random, re, struct, subprocess, sys

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parent.parent.parent
PROGRAM = HERE.parent / 'kova-out/dev/pure_check'
def ours(questions):
    out = subprocess.run([PROGRAM], input=''.join(json.dumps(q) + '\n' for q in questions), capture_output=True, text=True, check=True).stdout
    return [json.loads(l) for l in out.split('\n')[:-1]]
def oracle(jobs):
    out = subprocess.run([HERE / 'oracle/net_oracle.sh'], input=''.join(json.dumps(j) + '\n' for j in jobs), stdout=subprocess.PIPE, text=True, check=True).stdout
    return [json.loads(l) for l in out.splitlines()]
bad = 0
def compare(what, questions, want, got):
    global bad
    good = 0
    shown = 0
    for q, w, g in zip(questions, want, got, strict=True):
        if w == g: good += 1
        else:
            shown += 1
            if shown <= 8 or '-v' in sys.argv: print(f'   {what} {str(q)[:300]}\n     wanted {str(w)[:400]}\n     ours   {str(g)[:400]}')
    bad += len(want) - good
    print(f'{what}: {good} of {len(want)}')

# Globs: known ones, and random ones over a small alphabet.
random.seed(7)
bases = [None, 'http://localhost:3000', 'https://a.test/dir/page', 'HTTP://A.test/x/', 'nonsense', 'https://a.test/?q=1']
globs = ['**/*', '**', '*', '**/api/*', '**/api/**', '/api/*', './x', '../x', 'x?y=1', '**/x?y=1', '**/*.{png,jpg}', '**/{a,b}/*', 'https://**/*.js', 'http*://a.test/**', '{http,https}://a.test/*', 'https://A.TEST/Foo', 'https://a.test', 'https://a.test/', '',
         '\\*', '**/\\?x', 'https://a.test/a\\\\?b', '**/{x', '**/x}', '{a,{b,c}}', 'https://a.test/$x', '**/a+b(c)', 'about:blank', 'data:*', '/?q=*', '**?q=1', '*.js', 'ws://a.test/*', '**/ws', 'https://*.a.test/**', 'https://a.test:443/x', 'https://a.test/%41', 'https://a.test/é', '/a//b/***/c', '**/a/**/b']
urls = ['http://localhost:3000/api/x', 'http://localhost:3000/', 'https://a.test/', 'https://a.test/api/x', 'https://a.test/api/x/y', 'https://a.test/x?y=1', 'https://a.test/dir/x', 'https://a.test/x', 'https://a.test/i.png', 'https://a.test/a/z', 'https://a.test/Foo', 'https://a.test/foo', 'about:blank', 'data:text/plain,x',
        'https://a.test/?q=1', 'https://a.test/a?b', 'https://a.test/$x', 'https://a.test/a+b(c)', 'ws://a.test/ws', 'wss://a.test/ws', 'ws://localhost:3000/api/x', 'https://s.a.test/x', 'https://a.test/%41', 'https://a.test/%C3%A9', 'https://a.test/a//b/q/w/c', 'https://a.test/a/b', 'https://a.test/a/q/b', 'https://a.test/*']
questions = [{'op': 'glob', 'glob': g, 'base': b, 'url': u, 'socket': s} for g, b, u, s in itertools.product(globs, bases, urls, (False, True))]
parts = ['*', '**', '/', 'a', 'b', '.', '?', '{', ',', '}', 'a.test', 'https://', '\\', 'x=1', '$']
for _ in range(20000):
    g = ''.join(random.choice(parts) for _ in range(random.randint(1, 8)))
    questions.append({'op': 'glob', 'glob': g, 'base': random.choice(bases), 'url': 'https://a.test/' + ''.join(random.choice(['a', 'b', '/', '.', '?', ',', 'x=1', '$']) for _ in range(random.randint(0, 5))), 'socket': False})
NODE = '''const m = require(process.argv[1] + '/lib/utils/isomorphic/urlMatch.js')
for (const l of require('fs').readFileSync(0, 'utf8').split('\\n')) { if (!l) continue; const q = JSON.parse(l)
  try { console.log(JSON.stringify(q.glob === '' ? m.urlMatches(q.base ?? undefined, q.url, new RegExp(m.resolveGlobToRegexPattern(q.base ?? undefined, '', q.socket))) : m.urlMatches(q.base ?? undefined, q.url, q.glob, q.socket))) } catch (e) { console.log('null') } }'''
want = [json.loads(l) for l in subprocess.run(['node', '-e', NODE, ROOT / '.suites/playwright-core'], input=''.join(json.dumps(q) + '\n' for q in questions), capture_output=True, text=True, check=True).stdout.splitlines()]
compare('globs', questions, want, ours(questions))

A = 'https://a.test/'
datas = ['data:,', 'data:,x', 'data:x,y', 'data:text/html,<b>', 'data:text/html;charset=utf-8,%C3%A9', 'data:;charset=x,1', 'data:;base64,eHl6', 'data:;BASE64,eHl6', 'data:text/plain;base64;x,eHl6', 'data:;base64;base64,eHl6', 'data:text/plain;base64 ,eHl6',
         'data:text/plain; base64,eHl6', 'data:;base64,e H l 6', 'data:;base64,eHl', 'data:;base64,eH==', 'data:;base64,eH=', 'data:;base64,e', 'data:;base64,eHl6%3D', 'data:;base64,%65Hl6', 'data:;base64,e-_/', 'data:text/plain;charset="a b",x', 'data: text/css ,x', 'data:TEXT/CSS,x', 'data:text/css;A=B;a=c,x',
         'data:/x,y', 'data:text/,y', 'data:text/a b,y', 'data:image/svg+xml,<svg xmlns="http://www.w3.org/2000/svg"/>', 'data:,a%2', 'data:,a%zz', 'data:,a#b', 'data:,a?b', 'data:,\u00e9', 'data:application/json,{"a":1}', 'data://a/,b', 'data:text/plain;,x', 'data:text/plain;;charset=y,x', 'data:text/html;charset=,x', 'DATA:,x', 'data:text/plain;charset=a;charset=b,x', 'data:;x=y,x', 'data:;x=y;charset=q,x', 'data:x;charset=q,x', 'data:text/html;CHARSET=q,x', 'data:text/html; charset=q,x', 'data:text/html;charset=q ,x', 'data: ,x', 'data:text/html;base64,', 'data:text/plain;charset=utf-8;base64,eHl6', 'data:nocomma']
forms = [[('a', 'b', None, None)], [('a"b', 'c', None, None), ('n\nl', 'x\ny\r\nz\rw', None, None)], [('f', 'data', 'x.txt', 'text/plain'), ('g', '', '', '')], [('é', 'ü', 'n"\n\\a.png', 'image/png')], [], [('a b', 'c+d&e=f', None, None), ('', '', None, None)], [('emoji', '\U0001F600', None, None), ('x', '*-._~!\'()', None, None)]]
SUBMIT = '''(async (forms) => { const f = document.createElement('iframe'); f.name = 'f'; document.body.append(f)
for (const entries of forms) for (const type of ['multipart/form-data', 'application/x-www-form-urlencoded', 'text/plain']) {
  const form = document.createElement('form'); form.method = 'post'; form.enctype = type; form.target = 'f'; form.action = '/form'; form.acceptCharset = 'utf-8'
  for (const [name, value, file, kind] of entries) { const i = document.createElement('input'); i.name = name
    if (file === null) { i.type = 'hidden'; i.value = value } else { i.type = 'file'; if (file !== '') { const d = new DataTransfer(); d.items.add(new File([value], file, { type: kind })); i.files = d.files } }
    form.append(i) }
  document.body.append(form); const loaded = new Promise((r) => f.onload = r); form.submit(); await loaded } })(%s)'''
names = [('/x/report.pdf', None, 'application/pdf'), ('/x/report', None, 'application/pdf'), ('/x/', None, 'text/csv'), ('/', None, 'application/octet-stream'), ('/a%20b.txt', None, ''), ('/%E2%82%AC.txt', None, ''), ('/a%2Fb.txt', None, ''), ('/q.txt?name=z.csv', None, '')]
dispositions = ['attachment; filename=a.txt', 'attachment; filename="a b.txt"', 'attachment; filename="a\\"b.txt"', 'attachment; filename="a%20b.txt"', "attachment; filename*=UTF-8''%e2%82%ac%20rates.txt", "attachment; filename=x.txt; filename*=UTF-8''y.txt", "attachment; filename*=UTF-8''y.txt; filename=x.txt",
    "attachment; filename*=iso-8859-1'en'%A3.txt", 'attachment; filename="é.txt"', 'attachment; filename=../../etc/passwd', 'attachment; filename="c:\\\\x\\\\y.txt"', 'attachment; filename=".hidden"', 'attachment; filename="a/b:c*?.txt"', 'attachment; filename="trail. "', 'attachment; filename=""', 'attachment', 'ATTACHMENT; FILENAME=A.TXT',
    'attachment; filename = a.txt ', 'attachment; filename=a b.txt', "attachment; filename='a.txt'", 'attachment;filename=a.txt;x=y', 'attachment; filename="semi;colon.txt"', 'attachment; filename="noext"', "attachment; filename*=UTF-8''%ff.txt", "attachment; filename*=bogus''a.txt", 'attachment; filename="relatório.csv"', 'attachment; filename="a.tar.gz"', 'attachment; filename="  a.txt"',
    'attachment; filename="trail."', 'attachment; filename="trail.."', 'attachment; filename="a.txt "', 'attachment; filename="a.txt  "', 'attachment; filename=". a"', 'attachment; filename="..."', 'attachment; filename="a. ."', 'attachment; filename="~a"', 'attachment; filename="con"', 'attachment; filename="a\tb"', 'attachment; filename="a|b<c>.x"',
    'attachment; filename="_."', 'attachment; filename=" "', 'attachment; filename="a%00b.txt"', 'attachment; filename="a%2Fb.txt"', 'attachment; filename="a.lnk"', 'attachment; filename="$x%5E#.txt"',
    'attachment; filename="a~"', 'attachment; filename="a~b"', 'attachment; filename="_"', 'attachment; filename="__"', 'attachment; filename="_a"', 'attachment; filename="~"', 'attachment; filename="."', 'attachment; filename="?"', 'attachment; filename="??"', 'attachment; filename=". "', 'attachment; filename="a​b.txt"', 'attachment; filename="aux.txt"']
downloads = [(p, 'attachment', t) for p, _, t in names] + [('/base.bin', d, 'application/octet-stream') for d in dispositions] + [('/base.bin', 'attachment; filename="noext"', t) for t in ('image/png', 'application/json', 'text/html')]
# Bodies that `formData()` reads or refuses: whole ones with a piece or two added, taken out or put elsewhere, and headers of every kind.
D = 'Content-Disposition: form-data; name='
whole = ['--b', '\r\n', D + 'a', '\r\n', '\r\n', '1', '\r\n', '--b', '\r\n', D + '"c"; filename="f"', '\r\n', 'Content-Type: image/png', '\r\n', '\r\n', 'xy', '\r\n', '--b', '--', '\r\n']
pieces = ['--b', '--b--', '--', '-', 'b', '\r\n', '\r', '\n', ' ', '\t', ' \t ', 'x', '\0', ':', 'X: y', D + 'z', 'Content-Type: a/b', '\r\n--b', '\r\n\r\n', '\x0b']
reads = [f'--b{x}\r\n{D}a\r\n\r\n1\r\n--b{y}\r\n{D}c\r\n\r\n2\r\n--b--{z}' for x in ('', ' ', '\t', ' \t', 'x', '-') for y in ('', ' ', ' x') for z in ('', '\r\n', ' ', ' \t', '  \r\nmore', 'x', '\r', '\n', '\r\n\r\n', '--', '-')]
reads += ['', 'x', '--b', '--b\r\n', '--b--', '--b--\r\n', '--b--x', '\r\n--b--\r\n', '--b--b--\r\n', '--b --', '--b-- ', 'x\r\n--b--', '\r\n', '--b\r\n\r\n\r\n--b--', '--b\r\n--b--']
heads = [D + 'a', D + '"a"', D + '"a\\\\"b"', D + '"a%22b"', D + '"a%0D%0Ab"', D + '"a%0ab"', D + '"a%41"', D + '"\xc3\xa9"', D + '"\xff"', D + "'a'", D + 'a b', D + '"a" b', D + '""', D, D + '"a', D + 'a; name=c', D + 'a;', D + 'a;;', D + 'a; x', D + 'a; x=y', D + ' a', D + 'a ',
         'content-disposition:form-data;name=a', 'CONTENT-DISPOSITION: FORM-DATA; NAME=a', 'Content-Disposition : form-data; name=a', ' ' + D + 'a', 'Content-Disposition: form-data ; name = a', 'Content-Disposition: form-data; name*=UTF-8\'\'a', 'Content-Disposition: form-data',
         'Content-Disposition: attachment; name=a', 'Content-Disposition: name=a', 'Content-Disposition:', 'Content-Disposition: form-data, name=a', 'Content-Disposition: form-data name=a', 'X: y', 'nothing', 'nothing\r\n' + D + 'a', ':\r\n' + D + 'a', D + 'a\r\n b', D + 'a\r\n; filename=f',
         D + 'a\r\n' + D + 'c', D + 'a\r\nX', D + 'a\r\nX:', D + 'a\r\nContent-Type: text/html', D + 'a\r\nContent-Type: text/plain; charset=iso-8859-1', D + 'a\r\nContent-Transfer-Encoding: base64', D + 'a\nX: y', D + 'a\rX: y', D + 'a\0', 'X\0: y\r\n' + D + 'a']
F = D + 'a; filename='
heads += [F + 'f', F, F + '""', F + '"a\\\\"b"', F + '"a\\\\\\\\b"', F + '"c:\\\\d\\\\e.txt"', F + '"a%22b%0D%0A"', F + '"x/y"', F + '"\xc3\xa9"', F + '"\xff"', F + 'a b', F + 'f; filename*=UTF-8\'\'g', D + "a; filename*=UTF-8''g", D + "a; filename*=UTF-8''%C3%A9; filename=h"]
heads += [F + 'f\r\nContent-Type:' + t for t in ('', ' ', ' x', ' IMAGE/PNG', ' image/png; a=B', ' text/plain;charset=UTF-8 ', ' image/png\r\nContent-Type: a/b', ' \xe9/x', ' a/b c', ' a/b, c/d', ' , a/b', ' ,', ' \xc3\xa9/x', ' "a, b"', ' a/b\r\n ;c=d', ' a/b\r\n\r;c=d')] + [', ' + D + 'a', 'Content-Disposition: , form-data; name=a', 'X: "\r\n' + D + 'a', 'X\r\n ' + D + 'a', 'X: y\r\n ' + D + 'a', 'X: y\0 ' + D + 'a', '\r' + D + 'a']
heads += [D + v for v in ('"a\\"b"', '"a\\"', '"a, b"', "'a, b'", '"a\\\\", b', 'a, ; filename=f', 'a\r\n\t; filename=f', 'a\0 ; filename=f', 'a, b', '(a)', 'a/b', 'a=b', '"a"; filename', '"a"; filename=', '"a"; =x', '"a";filename="f";', '\\\\a', '"a\\\\', 'a; NAME=c', 'a; filename=f; filename=g', '\x7f', '"a\tb"', '"\x01"', 'a\x0b')]
texts = ['\xc3\xa9', '\xff', '\xc3', '\xef\xbb\xbfx', '\xef\xbb\xbf', 'x\xef\xbb\xbf', '\0', '\r', '\n', '\r\n', '--b', '\r\n-b', '\r\n--', '\xed\xa0\x80']
reads += [f'--b\r\n{h}\r\n\r\n\xc3\xa9\r\n--b--\r\n' for h in heads]
reads += [f'--b\r\n{D}a\r\n\r\n{t}\r\n--b\r\n{D}c\r\n\r\n{u}\r\n--b\r\n{F}f\r\n\r\n{t}\r\n--b--' for t in texts for u in texts]
for _ in range(3000):
    body = whole[:]
    for _ in range(random.randint(1, 3)):
        at = random.randrange(len(body))
        match random.randrange(4):
            case 0: del body[at]
            case 1: body.insert(at, random.choice(pieces))
            case 2: body[at] = random.choice(pieces)
            case 3: body.insert(at, body.pop(random.randrange(len(body))))
    reads.append(''.join(body))
READ = '''(async (all) => { const out = []; for (const s of all) try {
  const f = await new Response(Uint8Array.from(s, (c) => c.charCodeAt(0)), { headers: { 'Content-Type': 'multipart/form-data; boundary=b' } }).formData()
  out.push([...f].map(([n, v]) => typeof v === 'string' ? [n, v] : [n, v.name, v.type, v.size])) } catch { out.push('refused') } return out })(%s)'''
jobs = [{'pages': {A: {}}, 'goto': [A], 'eval': '''(async (us) => { const out = []; for (const u of us) try { const r = await fetch(u); const b = new Uint8Array(await r.arrayBuffer()); out.push({ type: r.headers.get('content-type'), body: btoa(String.fromCharCode(...b)) }) } catch { out.push(null) } return out })(%s)''' % json.dumps(datas)},
        {'pages': {A: {}, A + 'form': {}}, 'goto': [A], 'eval': SUBMIT % json.dumps(forms), 'wait': 200}]
read_at = len(jobs)
jobs.append({'pages': {A: {}}, 'goto': [A], 'eval': READ % json.dumps(reads)})
first_download = len(jobs)
for path, disposition, kind in downloads:
    u = 'https://a.test' + path
    jobs.append({'pages': {u: {'headers': [['Content-Disposition', disposition.encode().decode('latin-1')], ['Content-Type', kind or 'application/octet-stream']], 'body': 'x'}, u.split('?')[0]: {'headers': [['Content-Disposition', disposition.encode().decode('latin-1')], ['Content-Type', kind or 'application/octet-stream']], 'body': 'x'}}, 'goto': [u], 'wait': 150})
# What `<audio>` makes of answers: a WAV file of silence without a byte over 0x7F, which the server here couldn't send.
size = 96256
wav = (b'RIFF' + struct.pack('<I', 36 + size) + b'WAVEfmt ' + struct.pack('<IHHIIHH', 16, 1, 1, 8000, 8000, 1, 8) + b'data' + struct.pack('<I', size) + b'\x40' * size)
assert max(wav) < 0x80
n = len(wav)
media = [(200, None, None), *((200, 'Accept-Ranges', v) for v in ('bytes', 'none', 'BYTES', 'x, bytes', 'bytesque')), (206, None, None), (206, 'Accept-Ranges', 'bytes'),
         *((206, 'Content-Range', v) for v in (f'bytes 0-{n - 1}/{n}', f'bytes 0-{n - 1}/*', f'bytes 5-{n - 1}/{n}', 'what', f'bytes  0-{n - 1}/{n}', f'BYTES 0-{n - 1}/{n}', f'bytes 0-{n - 1} / {n}', f'bytes=0-{n - 1}/{n}', f'bytes 0-{n - 1}/{n},x', f'bytes 0-{n}/{n}', f'bytes 0-{n - 1}/0', f'bytes 0--1/{n}', f'bytes 0-{n - 1001}/{n}')),
         *((s, 'Accept-Ranges', 'bytes') for s in (201, 203, 204, 299, 404, 416, 500))]
LISTEN = """new Promise((r) => { const a = new Audio(%s); a.preload = 'auto'; const d = () => r(a.error ? 'unusable' : a.seekable.length && a.seekable.end(0) > 0 ? 'parts' : 'whole')
  a.onloadedmetadata = () => setTimeout(d, 50); a.onerror = d; setTimeout(() => r('nothing'), 4000) })"""
first_media = len(jobs)
for status, name, value in media:
    jobs.append({'pages': {A: {}, 'https://b.test/a.wav': {'status': status, 'headers': [['Content-Type', 'audio/wav'], *([[name, value]] if name else [])], 'body': wav.decode()}}, 'goto': [A], 'eval': LISTEN % '"https://b.test/a.wav"'})
jobs.append({'pages': {A: {}}, 'goto': [A], 'eval': LISTEN % json.dumps('data:audio/wav;base64,' + base64.b64encode(wav).decode())})
answers = oracle(jobs)
compare('data URLs', datas, answers[0]['evals'][0], ours([{'op': 'data', 'url': u} for u in datas]))
bodies = [r for r in answers[1]['requests'] if r['method'] == 'POST']
questions, want = [], []
for i, entries in enumerate(forms):
    whole, coded, plain = [r['body'].encode('latin-1').decode() for r in bodies[3 * i:3 * i + 3]]
    boundary = next(v for n, v in bodies[3 * i]['headers'] if n == 'Content-Type').split('boundary=')[1]
    questions.append({'op': 'multipart', 'boundary': boundary, 'entries': [{'name': n, 'value': v, **({} if f is None else {'file': f, 'type': k})} for n, v, f, k in entries if n]})
    want.append({'multipart': whole, 'coded': coded, 'plain': plain, 'back': len(questions[-1]['entries'])})
compare('forms', forms, want, ours(questions))
compare('forms read', reads, answers[read_at]['evals'][0], ours([{'op': 'read_form', 'body': b} for b in reads]))
compare('names of downloads', downloads, [(a['downloads'] or [None])[0] for a in answers[first_download:first_media]], ours([{'op': 'download', 'url': 'https://a.test' + p, 'disposition': d, 'type': k or 'application/octet-stream'} for p, d, k in downloads]))
compare('media', media + ['data:'], [a['evals'][0] for a in answers[first_media:]],
        ours([{'op': 'media', 'url': 'https://b.test/a.wav', 'status': str(s), **({k: v} if k else {})} for s, k, v in media] + [{'op': 'media', 'url': 'data:audio/wav,x', 'status': '200'}]))
h = {n: base64.b64encode(__import__('hashlib').new(n, b'body').digest()).decode() for n in ('sha256', 'sha384', 'sha512')}
cases = [('', True), ('x', True), ('sha256-' + h['sha256'], True), ('sha256-x', False), (f"sha256-x sha384-{h['sha384']}", True), (f"sha256-{h['sha256']} sha512-x", False), (f"sha512-{h['sha512']}?opt md5-x", True), (f"sha256-x sha256-{h['sha256']}", True)]
compare('integrity', [c for c, _ in cases], [w for _, w in cases], ours([{'op': 'sri', 'integrity': c, 'body': 'body'} for c, _ in cases]))
sys.exit(bool(bad))
