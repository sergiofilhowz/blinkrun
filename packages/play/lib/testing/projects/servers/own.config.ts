import { serve } from './base';
// `serve` is ours: Playwright runs the command, which does the same.
const proxies = { '/api': 'http://127.0.0.1:5392', '/ws': 'ws://127.0.0.1:5392' };
const command = `node "$SERVE" '${JSON.stringify({ directory: 'dist', host: '127.0.0.1', port: 5391, fallback: 'index.html', proxies: Object.entries(proxies).map(([prefix, target]) => ({ prefix, target, stripPrefix: true })) })}'`;
const own: any = { directory: 'dist', proxies };
export default serve([{ command: 'node api.mjs', url: 'http://127.0.0.1:5392' }, { command, url: 'http://127.0.0.1:5391', serve: own }], { testDir: './own', use: { baseURL: 'http://127.0.0.1:5391' } });
