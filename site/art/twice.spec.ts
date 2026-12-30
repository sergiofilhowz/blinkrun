import { test } from '@playwright/test'

// Run by make.sh with Blinkrun; twice.cjs is the same with Chromium.
test('the sample', async ({ page }) => {
  await page.setViewportSize({ width: 1200, height: 626 })
  await page.goto('http://127.0.0.1:4181/sample.html')
  await page.screenshot({ path: '/w/blinkrun.png' })
})
