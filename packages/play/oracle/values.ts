// `expect` for values, as lib/testing/expect.ts runs it, on this engine: realm file://…/values.ts <values.mjs> <file for the lines>
const N = (globalThis as any).__blinkrun;
N.requireModule('blinkrun:node/globals.ts');
N.requireModule('blinkrun:node/loader.ts');
N.requireModule('blinkrun:client/colors.ts').colors.enabled = true;
const lines: string[] = [], { expect } = N.requireModule('blinkrun:expect/index.ts');
await (await N.importModule('file://' + N.process.argv[1])).run(expect, (line: string) => lines.push(line));
N.requireModule('blinkrun:node/fs.ts').writeFileSync(N.process.argv[2], lines.join('\n') + '\n');
process.exit(0);
