import { fileURLToPath } from 'node:url';
import path from 'node:path';
const { require } = { require: 'its own' };
const inner = (module: string) => module;
export const own = [require, inner('given'), path.basename(fileURLToPath('file:///a/b'))].join();
