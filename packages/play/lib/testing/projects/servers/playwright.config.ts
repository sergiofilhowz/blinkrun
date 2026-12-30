import { serve } from './base';
export default serve({ command: 'node server.mjs 5391 300', url: 'http://127.0.0.1:5391', stdout: 'pipe', env: { GIVEN: 'yes' } });
