import { serve } from './base';
export default serve({ command: 'node server.mjs 5391', port: 5391, name: 'Own name', stdout: 'pipe', stderr: 'ignore', gracefulShutdown: { signal: 'SIGTERM', timeout: 2000 }, env: { GRACE: '1' } });
