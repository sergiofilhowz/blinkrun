import { test, expect } from '@playwright/test';
import http from 'node:http';
test('the server answers', async ({ baseURL }) => {
  const text = await new Promise(resolve => http.get(`http://127.0.0.1:${process.env.MY_SERVER_PORT ?? 5391}/a`, response => { let all = ''; response.on('data', data => (all += data)); response.on('end', () => resolve(all)); }));
  expect(text).toBe('GET /a');
  console.log('port', process.env.MY_SERVER_PORT, 'base', baseURL, process.env.PLAYWRIGHT_TEST_BASE_URL);
});
