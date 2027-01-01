#!/usr/bin/env python3
"""Programs that nest or chain one thing `n` deep, each kind by itself, and some that go around in a circle. None may end in
a crash: what is too deep is said, with its place.

  tools/deep.py [n] [name...]        IN=<folder of `swift` and `check`>, by default the development ones
"""
import concurrent.futures
import os
import subprocess
import sys
import tempfile

os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
IN = os.environ.get('IN', 'kova-out/dev')


def cases(n):
    L = '\n'
    c = {}
    c['parens'] = 'let x = '+'('*n+'1'+')'*n
    c['arrays'] = 'let x = '+'['*n+'1'+']'*n
    c['dicts'] = 'let x = '+'[1: '*n+'1'+']'*n
    c['tuples'] = 'let x = '+'(1, '*n+'1'+')'*n
    c['calls'] = 'func f(_ x: Int) -> Int { x }\nlet x = '+'f('*n+'1'+')'*n
    c['prefix'] = 'let x = '+'-1'
    c['nots'] = 'let b = true\nlet x = '+'!('*n+'b'+')'*n
    c['sum'] = 'let x = 1'+' + 1'*n
    c['sumlines'] = 'let x = 1'+'\n  + 1'*n
    c['ands'] = 'let b = true\nlet x = b'+' && b'*n
    c['power'] = 'infix operator **: P\nprecedencegroup P { associativity: right }\nfunc ** (a: Int, b: Int) -> Int { a }\nlet x = 1'+' ** 1'*n
    c['ternary'] = 'let b = true\nlet x = '+'b ? 1 : '*n+'2'
    c['ternaryleft'] = 'let b = true\nlet x = '+'b ? '*n+'1'+' : 2'*n
    c['members'] = 'class A { var a: A { self } }\nlet x = A()'+'.a'*n
    c['chaincalls'] = 'class A { func a() -> A { self } }\nlet x = A()'+'.a()'*n
    c['subscripts'] = 'class A { subscript(i: Int) -> A { self } }\nlet x = A()'+'[1]'*n
    c['chain'] = 'class A { var a: A? { self } }\nlet x = A().a'+'?.a'*n
    c['closures'] = 'let x = '+'{ '*n+'1'+' }'*n
    c['closurecalls'] = 'let x = '+'{ '*n+'1'+' }()'*n
    c['trailing'] = 'func f(_ b: () -> Void) {}\n'+'f { '*n+'}'*n
    c['ifs'] = 'let b = true\n'+'if b { '*n+'}'*n
    c['elseifs'] = 'let b = true\nif b { }'+' else if b { }'*n
    c['dos'] = 'do { '*n+'}'*n
    c['whiles'] = 'let b = false\n'+'while b { '*n+'}'*n
    c['fors'] = 'for _ in 0..<1 { '*n+'}'*n
    c['switches'] = 'let i = 1\n'+'switch i { default: '*n+'break'+' }'*n
    c['guards'] = 'func f(_ b: Bool) { '+'guard b else { return }; '*n+'}'
    c['ifexpr'] = 'let b = true\nlet x = '+'if b { 1 } else { '*n+'2'+' }'*n
    c['funcs'] = ''.join(f'func f{i}() {{ ' for i in range(n))+'}'*n
    c['types'] = ''.join(f'struct S{i} {{ ' for i in range(n))+'}'*n
    c['enums'] = ''.join(f'enum S{i} {{ case a; ' for i in range(n))+'}'*n
    c['optionals'] = 'var x: Int'+'?'*n+' = nil'
    c['arraytypes'] = 'var x: '+'['*n+'Int'+']'*n+' = []'
    c['generictypes'] = 'struct A<T> {}\nvar x: '+'A<'*n+'Int'+'>'*n+'?'
    c['tupletypes'] = 'var x: '+'(Int, '*n+'Int'+')'*n+'?'
    c['functypes'] = 'var x: '+'(Int) -> '*n+'Int'
    c['functypesleft'] = 'var x: '+'('*n+'Int'+') -> Int'*n
    c['parentypes'] = 'var x: '+'('*n+'Int'+')'*n
    c['compositions'] = 'protocol P {}\nvar x: any P'+' & P'*n
    c['aliases'] = 'typealias A0 = Int\n'+L.join(f'typealias A{i+1} = A{i}' for i in range(n))+f'\nlet x: A{n} = 1'
    c['aliasesback'] = f'let x: A{n} = 1\n'+L.join(f'typealias A{i+1} = A{i}' for i in reversed(range(n)))+'\ntypealias A0 = Int'
    c['aliasarrays'] = 'typealias A0 = Int\n'+L.join(f'typealias A{i+1} = [A{i}]' for i in range(n))+f'\nlet x: A{n} = []'
    c['aliasextend'] = 'typealias A0 = Int\n'+L.join(f'typealias A{i+1} = A{i}' for i in range(n))+f'\nextension A{n} {{ func g() {{}} }}'
    c['classes'] = 'class C0 { init() {}; func m() {} }\n'+L.join(f'class C{i+1}: C{i} {{ }}' for i in range(n))+f'\nC{n}().m()'
    c['classesback'] = f'C{n}().m()\n'+L.join(f'class C{i+1}: C{i} {{ }}' for i in reversed(range(n)))+'\nclass C0 { init() {}; func m() {} }'
    c['overrides'] = 'class C0 { init() {}; func m() {} }\n'+L.join(f'class C{i+1}: C{i} {{ override func m() {{ }} }}' for i in range(n))+f'\nC{n}().m()'
    c['protocols'] = 'protocol P0 { func m() }\n'+L.join(f'protocol P{i+1}: P{i} {{}}' for i in range(n))+f'\nstruct S: P{n} {{ func m() {{}} }}\nfunc f<T: P0>(_ t: T) {{}}\nf(S())'
    c['structs'] = 'struct S0 { var a = 1 }\n'+L.join(f'struct S{i+1} {{ var a = S{i}() }}' for i in range(n))+f'\nlet x = S{n}()'
    c['structsback'] = f'let x = S{n}()\n'+L.join(f'struct S{i+1}: Equatable {{ var a: S{i}; init() {{ a = S{i}() }} }}' for i in reversed(range(n)))+'\nstruct S0: Equatable { var a = 1 }\nlet y = x == x'
    c['globals'] = 'let g0 = 1\n'+L.join(f'let g{i+1} = g{i}' for i in range(n))
    c['globalsback'] = 'enum E {\n'+L.join(f'static let g{i+1} = g{i}' for i in reversed(range(n)))+f'\nstatic let g0 = 1 }}\nlet x = E.g{n}'
    c['patterns'] = 'let x = 1\nswitch x { case '+'('*n+'_'+')'*n+': break }'
    c['tuplepatterns'] = 'let '+'(a, '*1+'b'+')'*1+' = (1, 2)\nif case '+'(_, '*n+'_'+')'*n+' = 1 { }'
    c['optpatterns'] = 'let x: Int? = 1\nif case '+'.some('*n+'_'+')'*n+' = x { }'
    c['enumcase'] = 'indirect enum E { case a(E), b }\nlet x: E = '+'.a('*n+'.b'+')'*n
    c['texts'] = 'let x = '+'"\\('*min(n,20000)+'1'+')"'*min(n,20000)
    c['hashifs'] = '#if true\n'*n+'let x = 1\n'+'#endif\n'*n
    c['elseif'] = '#if A\n'+'#elseif A\n'*n+'#endif'
    c['conditions'] = '#if '+'('*n+'true'+')'*n+'\n#endif'
    c['conditionnots'] = '#if '+'!'*n+'true'+'\n#endif'
    c['conditionands'] = '#if true'+' && true'*n+'\n#endif'
    c['attrs'] = '@available(iOS 13, *) '*n+'func f() {}'
    c['wherelist'] = 'func f<T>(_ t: T) where '+', '.join(['T: Equatable']*n)+' {}'
    c['textsum'] = 'let x = "a"'+' + "a"'*n
    c['tries'] = 'func f() throws -> Int { 1 }\nlet x = '+'try! '*min(n,n)+'f()'
    c['awaits'] = 'func f() async -> Int { 1 }\nfunc g() async { _ = '+'await '*n+'f() }'
    c['casts'] = 'let x = 1'+' as Int'*n
    c['ises'] = 'let x: Any = 1\nlet y = x'+' as? Any'*n
    c['keypath'] = 'class A { var a: A { self } }\nlet x = \\A'+'.a'*n
    c['opens'] = '('*n
    c['openbraces'] = '{'*n
    c['openbrackets'] = '['*n
    c['openangles'] = 'let x: '+'A<'*n
    c['openfuncs'] = 'func f() { '*n
    c['openstructs'] = 'struct S { '*n
    c['openifs'] = 'if true { '*n
    c['openswitch'] = 'switch 1 { case 1: '*n
    c['comments'] = '/*'*n+'*/'*n+'\nlet x = 1'
    c['regex'] = 'let x = /'+'(?:'*n+'a'+')'*n+'/'
    c['somes'] = 'func f() -> '+'some '*n+'Equatable { 1 }'
    c['metas'] = 'let x: Int'+'.Type'*n+' = Int.self'
    c['lazies'] = 'class A { '+L.join(f'lazy var a{i+1} = a{i}' for i in reversed(range(n)))+'\nvar a0 = 1 }'
    c['returns'] = 'func f0() -> some Equatable { 1 }\n'+L.join(f'func f{i+1}() -> some Equatable {{ f{i}() }}' for i in range(n))+f'\nlet x = f{n}()'
    c['returnsback'] = f'let x = f{n}()\n'+L.join(f'func f{i+1}() -> some Equatable {{ f{i}() }}' for i in reversed(range(n)))+'\nfunc f0() -> some Equatable { 1 }'
    c['aliasloop'] = 'typealias A = B\ntypealias B = A\nextension A {}'
    c['aliasloop2'] = 'typealias A = A.B\nextension A {}'
    c['aliasloop3'] = 'struct S { typealias X = T.X }\nstruct T { typealias X = S.X }\nextension S.X {}\nlet x: S.X = 1'
    c['classloop'] = 'class A: B {}\nclass B: A {}\nlet x = A()'
    c['classloop3'] = 'class A: B {}\nclass B: C {}\nclass C: A {}\nlet x = A()\nextension A { func g() { super.h() } }'
    c['protocolloop'] = 'protocol A: B {}\nprotocol B: A {}\nstruct S: A {}'
    c['structloop'] = 'struct A { var b: B }\nstruct B { var a: A }\nlet x: A? = nil'
    c['enumloop'] = 'enum A { case b(B) }\nenum B { case a(A) }\nlet x: A? = nil'
    c['varloop'] = 'let a = b\nlet b = a'
    c['varloop2'] = 'struct S { var a = S().b; var b = S().a }'
    c['genericloop'] = 'struct A<T> { var b: B<A<T>>? }\nstruct B<T> { var a: A<B<T>>? }\nlet x = A<Int>()'
    c['assocloop'] = 'protocol P { associatedtype A: P where A.A == Self }\nstruct S: P { typealias A = T }\nstruct T: P { typealias A = S }'
    c['assocloop2'] = 'protocol P { associatedtype A; associatedtype B }\nextension P { typealias A = B; typealias B = A }\nstruct S: P {}'
    c['extendsloop'] = 'struct S {}\nextension S { typealias A = B }\nextension S { typealias B = A }\nextension S.A {}'
    return c


def run(job):
    tool, name, text, folder = job
    file = f'{folder}/{name}.swift'
    with open(file, 'w') as out:
        out.write(text + '\n')
    try:
        p = subprocess.run([f'{IN}/{tool}', '--lib=../../ios/lib', file], capture_output=True, text=True, errors='replace', timeout=60)
    except subprocess.TimeoutExpired:
        return f'=== {tool} {name}: no end after a minute'
    said = p.stdout + p.stderr
    if p.returncode < 0 or 'panic' in said:
        return f'=== {tool} {name}: {p.returncode} {said[:300]}'
    return ''


words = sys.argv[1:]
depth = int(words.pop(0)) if words and words[0].isdigit() else 3000
with tempfile.TemporaryDirectory() as folder:
    all_of_them = cases(depth)
    jobs = []
    for tool in ('check', 'swift'):
        os.mkdir(f'{folder}/{tool}')
        jobs += [(tool, k, v, f'{folder}/{tool}') for k, v in all_of_them.items() if not words or k in words]
    with concurrent.futures.ThreadPoolExecutor(int(os.environ.get('JOBS', 4))) as four:
        bad = [x for x in four.map(run, jobs) if x]
print(*bad, sep='\n', end='\n' if bad else '')
print(f'{len(jobs)} runs, {len(bad)} ended badly')
sys.exit(bool(bad))
