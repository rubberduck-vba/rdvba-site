import { expect, test } from '@playwright/test';
import { pageNamed } from '../pages.ts';

// Playwright turns off the cache that the Back button restores pages from. It is a setting of the whole browser, so this
// test has its own file.
test.use({ launchOptions: { ignoreDefaultArgs: ['--disable-back-forward-cache'] } });

test('a page restored by the Back button has the theme chosen since', async ({ page }) => {
    const theme = page.locator('html');
    await page.goto('/about');
    await expect(theme).toHaveAttribute('data-bs-theme', 'light');
    await page.evaluate(() => Object.assign(window, { restored: true }));
    await page.locator('header').getByRole('link', { name: pageNamed('news').title.en }).click();
    await expect(page).toHaveURL('/news');
    await page.getByRole('button', { name: /^Theme/ }).click();
    await expect(theme).toHaveAttribute('data-bs-theme', 'dark');

    // A restored page fires no load event.
    await page.goBack({ waitUntil: 'commit' });

    await expect(page).toHaveURL('/about');
    // Still there only if the page was restored rather than loaded again.
    expect(await page.evaluate(() => 'restored' in window)).toBe(true);
    await expect(theme).toHaveAttribute('data-bs-theme', 'dark');
});
