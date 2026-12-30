import { expect, test } from '@playwright/test'

test('blinkrun wins the race', async ({ page }) => {
  await page.goto('/')
  await page.locator('#again').click()
  await expect(page.locator('#na')).toHaveText('370')
  await expect(page.locator('#nb')).not.toHaveText('370')
})

test('a click on the eye changes its colour', async ({ page }) => {
  await page.goto('/')
  await page.getByRole('button', { name: /^Blink/ }).click()
  await expect(page.locator('html')).toHaveAttribute('data-eye', 'moss')
  await expect(page.getByRole('button', { name: 'Moss' })).toHaveAttribute('aria-pressed', 'true')
  await page.reload()
  await expect(page.locator('html')).toHaveAttribute('data-eye', 'moss')
})

test('the line between the two browsers moves', async ({ page }) => {
  await page.goto('/')
  await page.getByRole('slider').fill('80')
  await expect(page.locator('#twice')).toHaveAttribute('style', /--x: ?80%/)
})

test('without motion the race is already decided', async ({ page }) => {
  await page.emulateMedia({ reducedMotion: 'reduce' })
  await page.goto('/')
  await expect(page.locator('#na')).toHaveText('370')
  await expect(page.locator('#again')).toBeHidden()
})

for (const width of [360, 720, 1280]) {
  test(`nothing is wider than ${width} px`, async ({ page }) => {
    await page.setViewportSize({ width, height: 800 })
    await page.goto('/')
    expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBeLessThanOrEqual(width)
  })
}
