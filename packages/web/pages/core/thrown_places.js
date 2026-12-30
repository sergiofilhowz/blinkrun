(async () => {
  // The line and column that an `error` event tells, for what is thrown in one place and made in another.
  const out = {}, seen = [], hear = (e) => { seen.push(`${e.lineno}:${e.colno}`); e.preventDefault(); }; addEventListener('error', hear);
  const cases = {
    made_there: `  throw new Error('a');`,
    value: `  throw 5;`,
    value_far: `  throw   (5, 6);`,
    text_split: `throw 'a' +\n   'b';`,
    before: `const e = new Error('a');\n  throw e;`,
    before_same_line: `const e = new Error('a');  throw e;`,
    in_function: `function f() {\n    return new Error('a'); }\n  throw f();`,
    thrown_below: `function f() {\n    throw new Error('a'); }\n  f();`,
    value_below: `function f() {\n    throw 5; }\n  f();`,
    again: `try {\n throw new Error('a');\n} catch (e) {\n   throw e; }`,
    value_again: `try {\n throw 5;\n} catch (e) {\n   throw e; }`,
    finally: `try {\n throw 5;\n} finally {\n   0; }`,
    call_of_none: `const o = {};\n  o.x();`,
    get_of_none: `let o;\n  o.x.y;`,
    nobody: `\n   nobody;`,
    constant: `const c = 1;\n   c = 2;`,
    native: `\n   document.createElement('<');`,
    native_deep: `\n   [1].forEach(() => {\n document.body.appendChild(document); });`,
    getter: `const o = { get x() {\n   throw 5; } };\n  o.x;`,
    object: `\n  throw { message: 'm' };`,
    like_error: `\n  throw Object.create(new Error('m'));`,
    no_stack: `const e = new Error('m'); e.stack = 'x';\n   throw e;`,
    json: `\n   JSON.parse('{');`,
    dom_exception: `const e = new DOMException('a');\n  throw e;`,
    stack_limit: `const e = new Error('m'); Error.stackTraceLimit = 0; const g = new Error('n'); Error.stackTraceLimit = 10;\n   throw g;`,
    iterator: `\n  const [a] = 5;`,
    klass: `class A {}\n   A();`,
    template: "\n   throw `a${1}b`;",
    listener: `const t = new EventTarget(); t.addEventListener('x', () => {\n    throw 7; }); t.dispatchEvent(new Event('x'));`,
  };
  for (const [name, text] of Object.entries(cases)) {
    seen.length = 0; const s = document.createElement('script'); s.textContent = `{ ${text}\n}`; document.head.append(s); s.remove(); await new Promise((r) => setTimeout(r)); out[name] = seen.join(' ');
  }
  removeEventListener('error', hear); return out;
})()
