import { expect, test } from '@playwright/test';
import { pageNamed } from '../pages.ts';

// The Back button restores pages from a cache that Playwright turns off, and that its headless Chromium has only when asked.
// These are settings of the whole browser, so this test has its own file.
test.use({ launchOptions: { ignoreDefaultArgs: ['--disable-back-forward-cache'], args: ['--enable-bfcache'] } });

test('a page restored by the Back button has the theme chosen since', async ({ page }) => {
    const theme = page.locator('html');
    await page.goto('/about', { waitUntil: 'networkidle' });
    await expect(theme).toHaveAttribute('data-bs-theme', 'light');
    await page.evaluate(() => Object.assign(window, { restored: true }));
    await page.locator('header').getByRole('link', { name: pageNamed('news').title.en }).click();
    await expect(page).toHaveURL('/news');
    // The button answers once the page's script has run.
    await page.waitForLoadState();
    await page.getByRole('button', { name: /^Theme/ }).click();
    await expect(theme).toHaveAttribute('data-bs-theme', 'dark');

    // A restored page fires no load event.
    await page.goBack({ waitUntil: 'commit' });

    await expect(page).toHaveURL('/about');
    // Still there only if the page was restored rather than loaded again.
    expect(await page.evaluate(() => 'restored' in window)).toBe(true);
    await expect(theme).toHaveAttribute('data-bs-theme', 'dark');
});
