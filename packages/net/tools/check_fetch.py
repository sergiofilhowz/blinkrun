#!/usr/bin/env python3
"""Compares requests (headers, their order, cookies), redirects, CORS and the cache with Chromium's:
`kova build && tools/check_fetch.py [-v] [name]`. Needs docker."""
import hashlib, itertools, json, pathlib, subprocess, sys

HERE = pathlib.Path(__file__).resolve().parent
PROGRAM = HERE.parent / 'kova-out/dev/fetch_check'
A, S, B, P, Q, L = 'https://a.test', 'https://s.a.test', 'https://b.test', 'http://p.test', 'http://q.test', 'http://localhost'
OPEN = [['Access-Control-Allow-Origin', '*'], ['Access-Control-Allow-Headers', '*, authorization'], ['Access-Control-Allow-Methods', '*'],
        ['Access-Control-Expose-Headers', '*'], ['X-Seen', '1'], ['Cache-Control', 'no-store']]
def kind(origin, *more): return [['Access-Control-Allow-Origin', origin], ['Access-Control-Allow-Credentials', 'true'], ['Vary', 'Origin'], ['Cache-Control', 'no-store'], *more]
def to(code, where, *more): return {'status': code, 'headers': [['Location', where], ['Cache-Control', 'no-store'], *more]}
jobs = []
def job(name, asks, pages=None, page=A + '/dir/page?q=1', **more):
    jobs.append({'name': name, 'pages': {page: {}, **(pages or {})}, 'goto': [page], 'asks': asks, **more})
def ask(url, **init): return {'url': url, **init}

# Who asks whom, with what.
places = [A, S, B, P, L]
for here, there in itertools.product(places, places):
    if here[:5] == 'https' and there == P:
        continue  # Mixed content: Chromium blocks it before the network, and `web` judges it here.
    for credentials in ('same-origin', 'include', 'omit'):
        job(f'from {here} to {there} {credentials}', [
            ask(there + '/x', credentials=credentials), ask(there + '/x', credentials=credentials, method='POST', body='hi'),
            ask(there + '/x', credentials=credentials, mode='no-cors'), ask(there + '/x', credentials=credentials, mode='same-origin'),
            ask(there + '/x', credentials=credentials, method='PUT', headers=[['X-One', '1']], body='x')],
            {there + '/x': {'headers': kind(here, ['Set-Cookie', 'n=1; Path=/'], ['Set-Cookie', 'm=1; Path=/; SameSite=None; Secure'], ['Access-Control-Allow-Methods', 'PUT'], ['Access-Control-Allow-Headers', 'x-one, Content-Type']), 'body': 'hello'}},
            page=here + '/dir/page?q=1',
            cookies=[{'name': n, 'value': 'v', 'url': there, 'sameSite': s} for n, s in (('strict', 'Strict'), ('lax', 'Lax'))] + ([{'name': 'none', 'value': 'v', 'domain': there.split('/')[2], 'path': '/', 'sameSite': 'None', 'secure': True}] if there[:5] == 'https' else []))
# Referrer policies.
for policy in ('no-referrer', 'no-referrer-when-downgrade', 'same-origin', 'origin', 'strict-origin', 'origin-when-cross-origin', 'strict-origin-when-cross-origin', 'unsafe-url'):
    for here, there in ((A, A), (A, B), (P, P), (P, Q), (P, A), (L, B)):
        job(f'policy {policy} {here} {there}', [ask(there + '/x', referrerPolicy=policy, mode=m, method=v) for m in ('cors', 'no-cors') for v in ('GET', 'POST')], {there + '/x': {'headers': OPEN}},
            page=here + '/dir/page?q=1#part')
    for there in (A, B, P):
        job(f'leave by form {policy} {there}', [], page=A + '/dir/page?q=1', leave={'url': there + '/x', 'method': 'POST', 'referrerPolicy': policy})
    job(f'leave {policy}', [], page=A + '/dir/page?q=1', leave={'url': P + '/x', 'referrerPolicy': policy})
for here, there in ((A, A), (A, B), (A, S), (P, Q), (A, P), (P, A)):
    for method in ('GET', 'POST'):
        job(f'leave {here} {there} {method}', [], {there + '/r': to(302, there + '/end')}, page=here + '/p', leave={'url': there + '/r', 'method': method},
            cookies=[{'name': n, 'value': 'v', 'url': there, 'sameSite': s} for n, s in (('strict', 'Strict'), ('lax', 'Lax'))])
# Redirects.
end = {'headers': OPEN, 'body': 'end'}
for code in (300, 301, 302, 303, 304, 307, 308):
    job(f'redirect {code}', [ask('/r', method=m, **({'body': 'b'} if m not in ('GET', 'HEAD') else {})) for m in ('GET', 'HEAD', 'POST', 'PUT', 'DELETE')], {A + '/r': to(code, '/end'), A + '/end': end})
    job(f'redirect {code} away', [ask('/r', method='POST', body='b', headers=[['Authorization', 'x']]), ask('/r', headers=[['X-A', '1']])], {A + '/r': to(code, B + '/end'), B + '/end': end})
job('redirect chain', [ask(B + '/r'), ask(B + '/r', credentials='include')], {B + '/r': to(302, S + '/r', *OPEN[:3]), S + '/r': to(302, A + '/end', *OPEN[:3]), A + '/end': end})
job('redirect chain back', [ask('/r')], {A + '/r': to(302, S + '/r'), S + '/r': to(302, A + '/end', *OPEN[:3]), A + '/end': end})
job('redirect same third', [ask(B + '/r')], {B + '/r': to(302, B + '/end', *OPEN[:3]), B + '/end': end})
job('redirect no leave', [ask(B + '/r'), ask('/r2')], {B + '/r': to(302, B + '/end'), B + '/end': end, A + '/r2': to(302, B + '/none'), B + '/none': {}})
job('redirect manual', [ask('/r', redirect='manual'), ask('/r', redirect='error'), ask('/end', redirect='manual'), ask('/end', redirect='error')], {A + '/r': to(302, '/end'), A + '/end': end})
job('redirect loop', [ask('/r')], {A + '/r': to(302, '/r')})
job('redirect odd', [ask('/none'), ask('/bad'), ask('/data'), ask('/user'), ask('/frag#a'), ask('/rel'), ask('/empty')],
    {A + '/none': {'status': 302, 'body': 'x'}, A + '/bad': to(302, 'http://['), A + '/data': to(302, 'data:,x'), A + '/user': to(302, 'https://u:p@b.test/end'), A + '/frag': to(302, '/end'), A + '/rel': to(302, 'dir/../end?x y'),
     A + '/empty': to(302, ''), A + '/end': end, B + '/end': end})
job('redirect policy', [ask('/r'), ask('/r3')], {A + '/r': to(302, '/r2', ['Referrer-Policy', 'origin']), A + '/r2': to(302, '/end'), A + '/end': end, A + '/r3': to(302, '/end', ['Referrer-Policy', 'bogus, no-referrer, what'])})
job('redirect cookies', [ask('/r')], {A + '/r': to(302, '/end', ['Set-Cookie', 'a=1; Path=/'], ['Set-Cookie', 'b=2']), A + '/end': end})
job('redirect preflight', [ask(B + '/r', method='PUT')], {B + '/r': to(302, B + '/end', *OPEN[:3]), B + '/end': end})
# What answers allow.
def allow(*headers, status=200): return {'status': status, 'headers': [list(h) for h in headers], 'body': 'secret'}
O, M, H, C, G = 'Access-Control-Allow-Origin', 'Access-Control-Allow-Methods', 'Access-Control-Allow-Headers', 'Access-Control-Allow-Credentials', 'Access-Control-Max-Age'
answers = [allow(), allow((O, '*')), allow((O, A)), allow((O, B)), allow((O, A + '/')), allow((O, 'null')), allow((O, f'{A}, {B}')), allow((O, A), (O, B)), allow((O, 'what')), allow((O, '')), allow((O, 'HTTPS://A.TEST')),
           allow((O, A), (C, 'true')), allow((O, A), (C, 'TRUE')), allow((O, A), (C, 'false')), allow((O, '*'), (C, 'true')), allow((O, '*'), status=404)]
for i, a in enumerate(answers):
    job(f'answer {i}', [ask(B + '/x'), ask(B + '/x', credentials='include'), ask(B + '/x', method='DELETE'), ask(B + '/x', headers=[['X-A', '1']])], {B + '/x': a})
grants = [allow((O, '*'), (M, 'PUT'), (H, 'x-a')), allow((O, '*'), (M, 'put'), (H, 'X-A')), allow((O, '*'), (M, '*'), (H, '*')), allow((O, A), (C, 'true'), (M, '*'), (H, '*')), allow((O, '*'), (M, 'GET, POST ,PUT'), (H, 'x-b , x-a')),
          allow((O, '*'), (M, 'PUT'), (H, 'x-a'), status=204), allow((O, '*'), (M, 'PUT'), (H, 'x-a'), status=301), allow((O, '*'), (M, 'PUT'), (H, 'x-a'), status=500), allow((O, '*'), (H, 'x-a')), allow((O, '*'), (M, 'PUT'), (M, 'PATCH'), (H, 'x-a'), (H, 'x-b'))]
for i, g in enumerate(grants):
    job(f'grant {i}', [ask(B + '/x', method='PUT'), ask(B + '/x', headers=[['X-A', '1']]), ask(B + '/x', headers=[['X-A', '1']], method='PUT', credentials='include'), ask(B + '/x', headers=[['X-B', '1']]), ask(B + '/x', method='PATCH'), ask(B + '/x', headers=[['Authorization', '1']])], {B + '/x': g})
simple = [('Accept', 'a/b'), ('Accept', '"'), ('Accept', 'x' * 129), ('Accept-Language', 'pt-BR,x;q=0.1'), ('Accept-Language', 'a_b'), ('Content-Language', 'x'), ('Content-Type', 'text/plain'), ('Content-Type', 'text/plain;charset=x'),
          ('Content-Type', 'application/json'), ('content-type', 'APPLICATION/x-www-form-urlencoded'), ('Content-Type', 'text/plain; a="b"'), ('User-Agent', 'me'), ('Range', 'bytes=0-1'), ('Range', 'bytes=-1'), ('Range', 'bytes=0-1,2-3'), ('X-Z', ''), ('DPR', '1'), ('Cache-Control', 'no-cache')]
for i, (n, v) in enumerate(simple):
    job(f'simple {i} {n}', [ask(B + '/x', headers=[[n, v]], method='POST', body='x')], {B + '/x': {'headers': OPEN}})
job('many simple', [ask(B + '/x', headers=[['Accept', 'a' * 127], ['Accept-Language', 'b' * 127], ['Content-Language', 'c' * 127], ['Content-Type', 'text/plain;a=' + 'c' * 100]], method='POST', body='x')], {B + '/x': {'headers': OPEN}})
job('leave kept', [ask(B + '/x', method='PUT'), ask(B + '/x', method='PUT'), ask(B + '/x', method='DELETE'), ask(B + '/y', method='PUT'), ask(B + '/x', method='PUT', credentials='include'), {'wait': 1200}, ask(B + '/x', method='PUT')],
    {B + '/x': allow((O, A), (C, 'true'), (M, 'PUT, DELETE'), (G, '1')), B + '/y': allow((O, '*'), (M, 'PUT'), (G, '0'))})
job('exposed', [ask(B + '/x'), ask(B + '/y'), ask(B + '/z', credentials='include')], {B + '/x': allow((O, '*'), ('X-A', '1'), ('X-B', '2'), ('Set-Cookie', 'a=1'), ('Access-Control-Expose-Headers', 'x-a, Set-Cookie'), ('Cache-Control', 'no-store'), ('ETag', '"x"')),
    B + '/y': allow((O, '*'), ('X-A', '1'), ('X-A', '2'), ('Access-Control-Expose-Headers', '*'), ('Cache-Control', 'no-store')), B + '/z': allow((O, A), (C, 'true'), ('X-A', '1'), ('*', '3'), ('Access-Control-Expose-Headers', '*'), ('Cache-Control', 'no-store'))})
job('own headers', [ask('/x', headers=[['X-A', '1']]), ask('/x', headers=[['accept', 'text/x']]), ask('/x', headers=[['Accept-Language', 'de']]), ask('/x', headers=[['Authorization', 'Bearer x']]), ask('/x', headers=[['Content-Type', 'application/json']], method='POST', body='{}'),
                    ask('/x', headers=[['content-type', 'application/json'], ['authorization', 'Bearer x']], method='POST', body='{}'), ask('/x', headers=[['Range', 'bytes=0-1']]), ask('/x', headers=[['Cache-Control', 'max-age=5']]), ask('/x', headers=[['Pragma', 'x']]),
                    ask('/x', method='POST'), ask('/x', method='DELETE'), ask('/x', method='HEAD'), ask('/x', method='OPTIONS'), ask('/x', headers=[['If-None-Match', '"q"']])], {A + '/x': {'headers': OPEN, 'body': 'x'}})
# The cache.
N = 'n {n}'
modes = ('default', 'no-store', 'reload', 'no-cache', 'force-cache')
def day(days): 
    import datetime
    return (datetime.datetime(2026, 12, 28, tzinfo=datetime.timezone.utc) + datetime.timedelta(days=days)).strftime('%a, %d %b %Y %H:%M:%S GMT')
lives = {'nothing': [], 'max-age': [['Cache-Control', 'max-age=100']], 'max-age 1': [['Cache-Control', 'max-age=1']], 'no-store': [['Cache-Control', 'no-store, max-age=100']], 'no-cache': [['Cache-Control', 'no-cache'], ['ETag', '"1"']], 'etag': [['ETag', '"1"']],
         'etag and max-age 1': [['Cache-Control', 'max-age=1'], ['ETag', '"1"'], ['X-Kept', 'k']], 'expires': [['Expires', day(500)], ['Date', day(0)]], 'expired': [['Expires', day(-500)]], 'expires 0': [['Expires', '0'], ['ETag', '"1"']],
         'modified': [['Last-Modified', day(-1000)]], 'modified and date': [['Last-Modified', day(-1000)], ['Date', day(-30)]], 'immutable': [['Cache-Control', 'public, max-age=31536000, immutable']], 'must-revalidate': [['Cache-Control', 'max-age=100, must-revalidate']],
         'private': [['Cache-Control', 'private, max-age=100']], 's-maxage': [['Cache-Control', 's-maxage=100']], 'vary *': [['Cache-Control', 'max-age=100'], ['Vary', '*']], 'vary x-a': [['Cache-Control', 'max-age=100'], ['Vary', 'X-A']], 'vary encoding': [['Cache-Control', 'max-age=100'], ['Vary', 'Accept-Encoding']],
         'age': [['Cache-Control', 'max-age=100'], ['Age', '200']], 'pragma': [['Pragma', 'no-cache'], ['Expires', day(500)]], 'two max-ages': [['Cache-Control', 'max-age=0, max-age=100']], 'cookie': [['Cache-Control', 'max-age=100'], ['Set-Cookie', 'a=1']], 'swr': [['Cache-Control', 'max-age=0, stale-while-revalidate=100']]}
for name, headers in lives.items():
    job(f'cache {name}', [ask('/c'), ask('/c'), ask('/c', headers=[['X-A', '1']]), ask('/c'), {'wait': 1300}, ask('/c')] + [ask('/c', cache=m) for m in modes] + [ask('/c')], {L + '/c': {'headers': headers, 'body': N}}, page=L + '/dir/page?q=1')
for code in (200, 201, 203, 204, 206, 300, 301, 302, 307, 308, 400, 404, 410, 500):
    more = [['Location', '/end']] if code in (301, 302, 307, 308) else []
    for name, headers in (('kept', [['Cache-Control', 'max-age=100']]), ('silent', [])):
        job(f'cache status {code} {name}', [ask('/c'), ask('/c'), ask('/c', cache='force-cache')], {L + '/c': {'status': code, 'headers': headers + more, 'body': N if code != 204 else ''}, L + '/end': {'headers': OPEN, 'body': N}}, page=L + '/dir/page?q=1')
job('cache methods', [ask('/c'), ask('/c', method='HEAD'), ask('/c', method='POST'), ask('/c'), ask('/c', method='PUT'), ask('/c'), ask('/c'), ask('/c?x'), ask('/c#f')], {L + '/c': {'headers': [['Cache-Control', 'max-age=100']], 'body': N}, L + '/c?x': {'headers': [['Cache-Control', 'max-age=100']], 'body': 'x' + N}}, page=L + '/dir/page?q=1')
for method, body in itertools.product(('POST', 'PUT', 'DELETE', 'PATCH', 'OPTIONS'), ({}, {'body': 'b'})):
    for code in (200, 404):
        job(f'cache after {method} {body} {code}', [ask('/c'), ask('/c?go', method=method, **body), ask('/c?go', method=method, **body), ask('/c'), ask('/d'), ask('/d', method=method, **body), ask('/d')], {L + '/c': {'headers': [['Cache-Control', 'max-age=100']], 'body': N},
            L + '/d': {'status': code, 'headers': [['Cache-Control', 'max-age=100']], 'body': N}}, page=L + '/dir/page?q=1')
job('cache only', [ask('/c', cache='only-if-cached', mode='same-origin'), ask('/c'), ask('/c', cache='only-if-cached', mode='same-origin')], {L + '/c': {'headers': [['Cache-Control', 'max-age=0']], 'body': N}}, page=L + '/dir/page?q=1')
job('cache cors', [ask(P + '/c'), ask(P + '/c'), ask(P + '/d', mode='no-cors'), ask(P + '/d')], {P + '/c': {'headers': [['Cache-Control', 'max-age=100'], [O, '*']], 'body': N}, P + '/d': {'headers': [['Cache-Control', 'max-age=100']], 'body': N}}, page=L + '/dir/page?q=1')
job('login', [ask('/after')], {A + '/p': {'status': 401, 'login': 'Basic dTpwOsOp', 'headers': [['WWW-Authenticate', 'Basic realm="x"']], 'body': 'in'}, A + '/after': end}, page=A + '/p', options={'httpCredentials': {'username': 'u', 'password': 'p:é'}}, username='u', password='p:é')
job('login wrong', [ask('/after')], {A + '/p': {'status': 401, 'login': 'no', 'headers': [['WWW-Authenticate', 'Basic realm="x"']], 'body': 'in'}, A + '/after': end}, page=A + '/p', options={'httpCredentials': {'username': 'u', 'password': 'p'}}, username='u', password='p')
# What a context sets, and WebSockets.
AGENT = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/145.0.0.0 Safari/537.36'
for i, (options, pages) in enumerate(itertools.product(({'extraHTTPHeaders': {'X-Extra': '1'}}, {'extraHTTPHeaders': {'x-one': 'mine', 'Accept-Language': 'de', 'Referer': 'http://c.test/'}}, {'userAgent': AGENT}, {'locale': 'pt-BR'}, {'locale': 'de', 'userAgent': AGENT, 'extraHTTPHeaders': {'authorization': 'x'}}, {'extraHTTPHeaders': {'User-Agent': 'me', 'Origin': 'https://o.test'}}, {'extraHTTPHeaders': {'Cookie': 'k=v', 'Accept': 'a/b', 'Content-Type': 'c/d'}}, {'extraHTTPHeaders': {'If-None-Match': '"q"', 'Sec-Fetch-Site': 'none', 'Range': 'bytes=0-1'}}), ((A, A), (A, B), (P, P)))):
    here, there = pages
    job(f'context {i}', [ask(there + '/x', mode='no-cors'), ask(there + '/x', headers=[['X-One', '1']]), ask(there + '/r'), ask(there + '/x', method='POST', body='b'), ask(there + '/away', mode='no-cors')], {there + '/x': {'headers': OPEN}, there + '/r': to(302, '/x', *OPEN[:3]), there + '/away': to(302, (S if there[:5] == 'https' else Q) + '/x'), S + '/x': {}, Q + '/x': {}}, page=here + '/dir/page?q=1',
        options=options, extra=[[n, v] for n, v in options.get('extraHTTPHeaders', {}).items()], leave={'url': there + ('/x' if i % 2 else '/away')})
for i, (here, there) in enumerate(((A, 'wss://a.test'), (A, 'wss://s.a.test'), (A, 'wss://b.test'), (P, 'ws://p.test'), (P, 'ws://q.test'), (L, 'ws://localhost'), (P, 'wss://p.test'))):
    for options in ({}, {'extraHTTPHeaders': {'X-Extra': '1'}}, {'userAgent': AGENT, 'locale': 'pt-BR'}):
        site = there.replace('ws', 'http', 1)
        job(f'socket {i} {len(options)}', [], {there + '/s': {'headers': [['Set-Cookie', 'n=1; Path=/'], ['Set-Cookie', 'm=1; Path=/; SameSite=None; Secure']]}}, page=here + '/dir/page?q=1', sockets=[{'url': there + '/s'}, {'url': there + '/s?a', 'protocols': 'one two'}],
            options=options, extra=[[n, v] for n, v in options.get('extraHTTPHeaders', {}).items()],
            cookies=[{'name': n, 'value': 'v', 'url': site, 'sameSite': s} for n, s in (('strict', 'Strict'), ('lax', 'Lax'))] + ([{'name': 'none', 'value': 'v', 'domain': site.split('/')[2], 'path': '/', 'sameSite': 'None', 'secure': True}] if site[:5] == 'https' else []))
EVENTS = ['Content-Type', 'text/event-stream']
streams = {B + '/open': {'headers': [EVENTS, [O, '*']], 'body': 'data: x\n\n'}, B + '/known': {'headers': [EVENTS, *kind(A, ['Set-Cookie', 'n=1; Path=/; SameSite=None; Secure'])], 'body': 'data: x\n\n'},
           B + '/shut': {'headers': [EVENTS], 'body': 'data: x\n\n'}, S + '/open': {'headers': [EVENTS, [O, '*']], 'body': 'data: x\n\n'}, A + '/own': {'headers': [EVENTS], 'body': 'data: x\n\n'},
           B + '/third': to(302, S + '/open', [O, '*']), A + '/away': to(302, B + '/open')}
def events(url, credentials='same-origin'): return {'url': url, 'events': True, 'credentials': credentials, 'cache': 'no-store'}
for options in ({}, {'extraHTTPHeaders': {'X-Extra': '1'}}):
    job(f'events {len(options)}', [events(u, c) for u in ('/own', B + '/open', B + '/known', B + '/shut', B + '/third', '/away') for c in ('same-origin', 'include')], streams, options=options, extra=[[n, v] for n, v in options.get('extraHTTPHeaders', {}).items()],
        cookies=[{'name': 'none', 'value': 'v', 'domain': 'b.test', 'path': '/', 'sameSite': 'None', 'secure': True}])
job('data', [ask(u) for u in ('data:,x', 'data:text/html;charset=x,<p>%41', 'data:;base64,eHl6', 'data:what', 'data:bad,x', 'data:text/plain ; base64 ,eA', 'data:image/png;base64,e!')])
job('schemes', [ask(u) for u in ('ftp://x/', 'foo:bar', 'mailto:x')])

JS = '''(async (asks) => { const out = []; for (const a of asks) {
  if (a.wait) { await new Promise((r) => setTimeout(r, a.wait)); continue }
  const { url, ...init } = a
  if (a.events) { await new Promise((r) => { const s = new EventSource(url, { withCredentials: a.credentials === 'include' }); s.onmessage = s.onerror = () => { s.close(); r() } }); continue }
  try { const r = await fetch(url, init); out.push({ type: r.type, status: r.status, url: r.url, redirected: r.redirected, headers: [...r.headers], body: await r.text() }) } catch (e) { out.push({ error: String(e) }) }
} return out })(%s)'''
if len(sys.argv) > 1 and sys.argv[-1] != '-v':
    jobs = [j for j in jobs if j['name'].startswith(sys.argv[-1])]
for j in jobs:
    for c in j.get('cookies', []):
        if 'url' in c:
            url = c.pop('url')
            c.update(domain=url.split('/')[2], path='/', secure=url[:5] == 'https')
    j['eval'] = JS % json.dumps(j['asks'])
    if 'sockets' in j:
        j['eval'] = '''(async (list) => { for (const s of list) await new Promise((r) => { const w = new WebSocket(s.url, s.protocols ? s.protocols.split(' ') : []); w.onclose = r }); return [] })(%s)''' % json.dumps(j['sockets'])
    if 'leave' in j:
        l = j['leave']
        if l.get('method') == 'POST':
            j['then'] = f"(() => {{ const m = document.createElement('meta'); m.name = 'referrer'; m.content = '{l.get('referrerPolicy', '')}'; document.head.append(m); const f = document.createElement('form'); f.method = 'post'; f.action = '{l['url']}'; f.innerHTML = '<input name=a value=b>'; document.body.append(f); setTimeout(() => f.submit()) }})()"
        else:
            j['then'] = f"(() => {{ const a = document.createElement('a'); a.href = '{l['url']}'; a.referrerPolicy = '{l.get('referrerPolicy', '')}'; document.body.append(a); setTimeout(() => a.click()) }})()"
text = ''.join(json.dumps(j) + '\n' for j in jobs)
name = hashlib.sha256(text.encode() + (HERE / 'oracle/net_oracle.mjs').read_bytes()).hexdigest()
kept = PROGRAM.parent / 'fetch_check.oracle'
if not kept.exists() or kept.read_text().split('\n', 1)[0] != name:
    out = subprocess.run([HERE / 'oracle/net_oracle.sh'], input=text, stdout=subprocess.PIPE, text=True, check=True).stdout
    kept.write_text(name + '\n' + out)
theirs = [json.loads(l) for l in kept.read_text().splitlines()[1:]]
ours = [json.loads(l) for l in subprocess.run([PROGRAM], input=text, capture_output=True, text=True, check=True).stdout.splitlines()]
assert len(theirs) == len(ours) == len(jobs)

def requests(answer):
    out = []
    for r in answer['requests']:
        if r['url'].endswith('/favicon.ico'): continue
        head = [(n, '' if n.lower() == 'sec-websocket-key' else v) for n, v in r['headers'] if n.lower() not in ('host', 'connection', 'content-length')]
        out.append((r['method'], r['url'].split('#')[0], r['body'], head))
    return out
def cookies(answer): return sorted((c['name'], c['value'], c['domain'], c['path'], c['sameSite'], c['secure']) for c in answer['cookies'])
def seen(answer):
    out = []
    for r in answer['evals'][0] if answer['evals'] and isinstance(answer['evals'][0], list) else answer['evals']:
        if isinstance(r, dict) and 'headers' in r:
            # Node adds nothing, Chromium neither; a page without a type has none.
            r = {**r, 'url': r['url'].split('#')[0], 'headers': sorted(map(tuple, r['headers']))}
        out.append(r)
    return out
def said(answer): return [e for e in answer['errors'] if 'Access to' in e or 'Fetch API' in e]
counts = {k: [0, 0] for k in ('requests', 'order', 'seen', 'cookies', 'console')}
bad = []
for j, t, o in zip(jobs, theirs, ours):
    a, b = requests(t), requests(o)
    loose = lambda rs: [(m, u, x, sorted((n.lower(), v) for n, v in h)) for m, u, x, h in rs]
    # The place of a script's own headers hangs on the buckets of a hash table, and they move others: only requests without any.
    usual = lambda rs: [r for r in rs if not any(n.lower() in ('x-one', 'x-extra', 'x-a', 'x-b', 'x-z', 'authorization', 'content-language', 'range', 'cache-control', 'pragma', 'dpr', 'accept') and v != '*/*' and v[:3] not in ('max', 'no-') and v[:9] != 'text/html' or n.lower() == 'accept-language' and v != 'en-US' for n, v in r[3])]
    pairs = {'requests': (loose(a), loose(b)), 'order': (usual(a), usual(b)), 'seen': (seen(t), seen(o)), 'cookies': (cookies(t), cookies(o)), 'console': (said(t), said(o))}
    for k, (want, got) in pairs.items():
        counts[k][1] += 1
        if want == got: counts[k][0] += 1
        elif not (k == 'order' and pairs['requests'][0] != pairs['requests'][1]): bad.append((j['name'], k, want, got))
limit = 10**9 if '-v' in sys.argv else 12
for name, k, want, got in bad[:limit]:
    print(f'--- {name}: {k}')
    for i, (w, g) in enumerate(itertools.zip_longest(want, got)):
        if w != g:
            if k in ('requests', 'order') and w and g and w[:3] == g[:3]:
                print('  ', w[:3])
                w, g = ([h for h in w[3] if h not in g[3]], [h for h in g[3] if h not in w[3]]) if k == 'requests' else ([n for n, _ in w[3]], [n for n, _ in g[3]])
            print('   chromium', str(w)[:900]); print('   ours    ', str(g)[:900]); break
for k, (good, all_) in counts.items(): print(f'{k}: {good} of {all_} jobs as Chromium')
sys.exit(bool(bad))
