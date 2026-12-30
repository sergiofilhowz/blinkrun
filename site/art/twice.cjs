const { chromium } = require(process.env.PLAYWRIGHT_CORE)

;(async () => {
  const browser = await chromium.launch()
  const page = await browser.newPage({ viewport: { width: 1200, height: 626 } })
  await page.goto('http://127.0.0.1:4181/sample.html')
  await page.screenshot({ path: '/w/chromium.png' })
  console.log(`Chromium ${browser.version()}`)
  await browser.close()
})()
