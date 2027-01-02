import { test, expect } from '@playwright/test';
import fs from 'node:fs';
import crypto from 'node:crypto';

// How often the thread of the test has waited for something. To hand a piece of work to another thread is one wait at least.
const waits = () => +/^voluntary_ctxt_switches:\s*(\d+)/m.exec(fs.readFileSync('/proc/self/status', 'utf8'))![1];

for (const hash of ['sha1', 'sha256', 'sha512']) {
  test(`a key from a password, ${hash}`, async () => {
    const before = waits();
    const key = crypto.pbkdf2Sync('pencil', 'salt', 4096, 32, hash);
    const spent = waits() - before;
    expect(key.length).toBe(32);
    // Each of the 4096 turns hashes twice.
    expect(spent).toBeLessThan(400);
  });
}
