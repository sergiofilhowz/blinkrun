#!/bin/bash
# On a machine without fonts every test that wants a page says what to install, and those without a page go on.
D=$(cd "$(dirname "$0")" && pwd); BLINKRUN=${BLINKRUN:-$D/../../../../kova-out/release/blinkrun}
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT; cd "$work"
cat > a.spec.ts <<'T'
import { expect, test } from '@playwright/test'
test('with a page', async ({ page }) => { await page.setContent('<p>text</p>') })
test('without one', () => { expect(1).toBe(1) })
T
echo "export default { reporter: 'list' }" > playwright.config.ts
said=$(BLINKRUN_FONTS=$work/none "$BLINKRUN" test 2>&1); code=$?
bad() { echo "FAIL $1"; echo "$said"; exit 1; }
[ $code = 1 ] || bad "exit code $code"
grep -q 'apt-get install fonts-liberation' <<<"$said" || bad "it doesn't say what to install"
grep -q 'panic' <<<"$said" && bad "a panic"
grep -q '1 failed' <<<"$said" && grep -q '1 passed' <<<"$said" || bad "the other test"
echo "ok fonts"
