import { AxeBuilder } from '@axe-core/playwright';
import { expect, type Page, test } from '@playwright/test';
import { languages, pageNamed, pages } from '../pages.ts';

const accessibility = ['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa'];

const prefer = (page: Page, key: string, value: string) =>
    page.addInitScript(([key, value]) => localStorage.setItem(key!, value!), [key, value]);

const theme = (page: Page) => page.locator('html').getAttribute('data-bs-theme');

/** Opens the texts that unfold, so that they are checked too. */
const unfold = (page: Page) =>
    page.evaluate(() => { for (const fold of document.querySelectorAll<HTMLDetailsElement>('main details')) fold.open = true; });

for (const colours of ['light', 'dark']) {
    for (const listed of pages) {
        for (const language of languages) {
            const address = listed.addresses[language][0];
            test(`${address} has no error and no accessibility violation, ${colours}`, async ({ page }) => {
                const errors: string[] = [];
                page.on('console', message => { if (message.type() === 'error') errors.push(message.text()); });
                page.on('pageerror', error => errors.push(String(error)));
                await prefer(page, 'theme', colours);

                await page.goto(address);

                expect(await theme(page)).toBe(colours);
                await unfold(page);
                const { violations } = await new AxeBuilder({ page }).withTags(accessibility).analyze();
                expect(violations.map(violation => `${violation.id}: ${violation.nodes[0]?.html}`)).toEqual([]);
                expect(errors).toEqual([]);
            });
        }
    }
}

test('no page is wider than a phone', async ({ page }) => {
    await page.setViewportSize({ width: 375, height: 812 });
    for (const listed of pages) {
        for (const language of languages) {
            await page.goto(listed.addresses[language][0]);
            await unfold(page);
            expect(await page.evaluate(() => document.documentElement.scrollWidth), page.url()).toBeLessThanOrEqual(375);
        }
    }
});

test('an unknown address is a 404 with a page', async ({ page }) => {
    const answer = await page.goto('/no-such-page');
    expect(answer?.status()).toBe(404);
    await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
    const { violations } = await new AxeBuilder({ page }).withTags(accessibility).analyze();
    expect(violations.map(violation => violation.id)).toEqual([]);
});

test('the menu opens, closes on Escape and gives the focus back, by keyboard', async ({ page }) => {
    await page.goto('/about');
    const summary = page.locator('details[data-menu] > summary');
    const link = page.locator('details[data-menu]').getByRole('link', { name: pageNamed('roadmap').title.en });
    await summary.focus();
    await page.keyboard.press('Enter');
    await expect(link).toBeVisible();
    await page.keyboard.press('Tab');
    await page.keyboard.press('Escape');
    await expect(link).toBeHidden();
    await expect(summary).toBeFocused();
});

test('the menu closes on a click elsewhere', async ({ page }) => {
    await page.goto('/about');
    const link = page.locator('details[data-menu]').getByRole('link', { name: pageNamed('roadmap').title.en });
    await page.locator('details[data-menu] > summary').click();
    await expect(link).toBeVisible();
    await page.getByRole('heading', { level: 1 }).click();
    await expect(link).toBeHidden();
});

test('the menu closes when the focus leaves it', async ({ page }) => {
    await page.goto('/about');
    const link = page.locator('details[data-menu]').getByRole('link', { name: pageNamed('roadmap').title.en });
    await page.locator('details[data-menu] > summary').focus();
    await page.keyboard.press('Enter');
    await expect(link).toBeVisible();
    await page.keyboard.press('Shift+Tab');
    await expect(link).toBeHidden();
});

test('with storage refused, the theme and the language link still work', async ({ page }) => {
    const errors: string[] = [];
    page.on('pageerror', error => errors.push(String(error)));
    await page.addInitScript(() => Object.defineProperty(window, 'localStorage', {
        get: () => { throw new DOMException('refused', 'SecurityError'); },
    }));

    await page.goto('/a-propos');
    expect(await page.evaluate(() => { try { return typeof localStorage; } catch { return 'refused'; } })).toBe('refused');
    expect(await theme(page)).toBe('light');
    await page.getByRole('button', { name: /^Thème/ }).click();
    expect(await theme(page)).toBe('dark');
    await page.getByRole('link', { name: 'English' }).click();

    await expect(page).toHaveURL('/about');
    expect(errors).toEqual([]);
});

test('the theme changes by keyboard, and stays on the next page', async ({ page }) => {
    await page.goto('/about');
    const before = await theme(page);
    await page.getByRole('button', { name: /^Theme/ }).focus();
    await page.keyboard.press('Enter');
    const after = await theme(page);
    expect(after).not.toBe(before);
    await page.goto('/news');
    expect(await theme(page)).toBe(after);
});

test('the chosen theme is kept after a reload, and the page and the button show it', async ({ page }) => {
    const shows = async (colours: string, name: string) => {
        expect(await theme(page)).toBe(colours);
        await expect(page.getByRole('button', { name: /^Theme/ })).toHaveAccessibleName(name);
        await expect(page.locator('html')).toHaveCSS('color-scheme', colours === 'dark' ? 'dark' : 'normal');
    };
    await page.goto('/about');
    await shows('light', 'Theme: Light');
    await page.getByRole('button', { name: 'Theme: Light' }).click();
    await shows('dark', 'Theme: Dark');
    await page.reload();
    await shows('dark', 'Theme: Dark');
});

test('the language link goes to the same page, by keyboard', async ({ page }) => {
    await page.goto('/a-propos');
    await page.getByRole('link', { name: 'English' }).focus();
    await page.keyboard.press('Enter');
    await expect(page).toHaveURL('/about');
});

test('the root goes to the English home page for someone who chose English', async ({ page }) => {
    await page.goto('/a-propos');
    await page.getByRole('link', { name: 'English' }).click();
    await expect(page).toHaveURL('/about');
    await page.goto('/');
    await expect(page).toHaveURL('/home');
});

test('a link of the site to the root stays in French', async ({ page }) => {
    await prefer(page, 'display-language', 'en');
    await page.goto('/a-propos');
    await page.getByRole('link', { name: pageNamed('home').title.fr, exact: true }).click();
    await expect(page.locator('html')).toHaveAttribute('lang', 'fr');
    await expect(page).toHaveURL('/');
});

test.describe('without scripts', () => {
    test.use({ javaScriptEnabled: false, viewport: { width: 375, height: 812 } });

    test('the narrow header and its menu open', async ({ page }) => {
        await page.goto('/about');
        const link = page.locator('header').getByRole('link', { name: pageNamed('roadmap').title.en });
        await expect(link).toBeHidden();
        await page.locator('.nav-fold > summary').click();
        await page.locator('details[data-menu] > summary').click();
        await expect(link).toBeVisible();
    });
});
