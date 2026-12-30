// One realm: `runInNewContext` and `runInThisContext` run in it, the names of a sandbox as parameters.
const N = globalThis.__blinkrun;
export const runInThisContext = (code: string, options?: any) => N.runScript(code, typeof options === 'string' ? options : options?.filename ?? 'evalmachine.<anonymous>');
export const runInNewContext = (code: string, sandbox: any = {}, options?: any) => { const names = Object.keys(sandbox); return (0, eval)(`(function(${names.join(',')}){return eval(${JSON.stringify(code)})})`)(...names.map(n => sandbox[n])) ?? void options; };
export class Script { _code: string; _options: any; constructor(code: string, options?: any) { this._code = code; this._options = options; } runInThisContext() { return runInThisContext(this._code, this._options); } runInNewContext(sandbox?: any) { return runInNewContext(this._code, sandbox); } runInContext(sandbox: any) { return runInNewContext(this._code, sandbox); } }
export const createContext = (object: any = {}) => object, isContext = () => true, runInContext = runInNewContext;
export const compileFunction = (code: string, params: string[] = [], options?: any) => N.compileFunction(code, options?.filename ?? 'evalmachine.<anonymous>', params, false);
export default { Script, runInThisContext, runInNewContext, runInContext, createContext, isContext, compileFunction };
