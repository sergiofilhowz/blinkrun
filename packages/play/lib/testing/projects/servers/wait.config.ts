import { serve } from './base';
export default serve({ command: 'node server.mjs 5391', wait: { stdout: /listening on:(?<my_server_port>\d+)/ }, gracefulShutdown: { signal: 'SIGTERM', timeout: 2000 }, env: { GRACE: '1' } });
