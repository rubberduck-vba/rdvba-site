// The parts of a page that the backend fills in.
import { AxeBuilder } from '@axe-core/playwright';
import { expect, type Page, test } from '@playwright/test';
import { categories, message, posts } from './answers.ts';

test.use({ timezoneId: 'America/Toronto' });

const downloads = '/api/downloads/categories';
const latest = '/api/blog/latest';
const siteMessage = '/api/admin/sitemessage';

const answer = (page: Page, path: string, json: unknown) => page.route(`**${path}`, route => route.fulfill({ json }));
const fold = (page: Page, title: string) => page.locator('main details').filter({ has: page.getByRole('heading', { name: title }) });

test('the downloads show each version, with its link, size, date and checksum', async ({ page }) => {
    await page.goto('/telechargements');
    const versions = fold(page, 'Plateforme inventée').getByRole('listitem');
    await expect(versions).toHaveCount(2);

    const [newest, oldest] = [versions.nth(0), versions.nth(1)];
    await expect(newest.getByRole('heading')).toHaveText('Outil inventé, version 2.0');
    await expect(newest.getByRole('link', { name: 'Télécharger tool.zip' }))
        .toHaveAttribute('href', 'https://github.com/invented/tool/releases/download/v2.0/tool.zip');
    await expect(newest).toContainText('12,3 Mo');
    await expect(newest.locator('time')).toHaveText('1 février 2026');
    await expect(newest.locator('code')).toHaveText(categories[0]!.downloadItems[0]!.sha256);
    await expect(oldest.getByRole('heading')).toHaveText('Outil inventé, version 1.0');
    await expect(oldest.locator('time')).toHaveCount(0);
});

test('a category\'s address opens that category only, and the others open them all', async ({ page }) => {
    const [platform, archives] = [fold(page, 'Invented platform'), fold(page, 'Invented archives')];
    await page.goto('/downloads/archives');
    await expect(archives).toHaveAttribute('open');
    await expect(platform).not.toHaveAttribute('open');
    // The second has no published file, so it isn't in the answer.
    for (const address of ['/downloads', '/downloads/rubberduck-v2-x']) {
        await page.goto(address);
        await expect(archives).toHaveAttribute('open');
        await expect(platform).toHaveAttribute('open');
    }
});

test('a checksum is copied by keyboard, and the page says so', async ({ page, context }) => {
    await context.grantPermissions(['clipboard-read', 'clipboard-write']);
    await page.goto('/downloads');
    const button = page.getByRole('button', { name: 'Copy the checksum of tool.zip, 1.0' });
    await button.focus();
    await page.keyboard.press('Enter');
    await expect(page.getByRole('status').filter({ hasText: 'Copied' })).toBeVisible();
    expect(await page.evaluate(() => navigator.clipboard.readText())).toBe(categories[0]!.downloadItems[1]!.sha256);
});

test('when the browser refuses to copy, the page says what to do', async ({ page }) => {
    await page.addInitScript(() => Object.defineProperty(navigator, 'clipboard', {
        value: { writeText: () => Promise.reject(new DOMException('refused', 'NotAllowedError')) },
    }));
    await page.goto('/downloads');
    await page.getByRole('button', { name: 'Copy the checksum of tool.zip, 2.0' }).click();
    await expect(page.getByText('Select the text to copy it.')).toBeVisible();
});

test('the news shows the posts as text, each with its link and its day where the reader is', async ({ page }) => {
    await page.goto('/news');
    const first = page.locator('main').getByRole('listitem').first();
    const { title, url } = posts.items[0]!;
    await expect(first.getByRole('link', { name: title, exact: true })).toHaveAttribute('href', url);
    await expect(first.locator('time')).toHaveText('January 31, 2026');
});

const lists = [
    { address: '/downloads', path: downloads, empty: [], none: 'There are no downloads here', elsewhere: 'https://github.com/rubberduck-vba/RDCore/releases' },
    { address: '/news', path: latest, empty: { items: [] }, none: 'There are no posts here', elsewhere: 'https://rubberduckvba.blog' },
];

for (const { address, path, empty, none, elsewhere } of lists) {
    const isElsewhere = (page: Page) => expect(page.locator(`main a[href="${elsewhere}"]`)).toBeVisible();

    test(`${address} says that it is loading, then that there is nothing`, async ({ page }) => {
        let release = () => {};
        const held = new Promise<void>(resolve => { release = resolve; });
        await page.route(`**${path}`, async route => {
            await held;
            await route.fulfill({ json: empty });
        });
        await page.goto(address);
        await expect(page.locator('main').getByRole('status')).toContainText('Loading');
        release();
        await expect(page.locator('main').getByRole('status')).toContainText(none);
        await isElsewhere(page);
    });

    for (const [failure, response] of Object.entries({
        'the switch is off': { status: 404 },
        'the backend fails': { status: 500 },
        'the answer is not JSON': { status: 200, contentType: 'text/html', body: '<p>a proxy\'s page</p>' },
    })) {
        test(`${address} says where to go when ${failure}`, async ({ page }) => {
            await page.route(`**${path}`, route => route.fulfill(response));
            await page.goto(address);
            await expect(page.locator('main').getByRole('status')).toContainText('Try again later');
            await isElsewhere(page);
        });
    }

    test(`${address} without scripts has its links, and waits for nothing`, async ({ browser, baseURL }) => {
        const page = await browser.newPage({ javaScriptEnabled: false, baseURL });
        await page.goto(address);
        await expect(page.getByText('Loading')).toBeHidden();
        await isElsewhere(page);
        await page.close();
    });
}

test('the message shows in the page\'s language, and stays closed until another replaces it', async ({ page }) => {
    const banner = (text: string) => page.getByRole('status').filter({ hasText: text });
    await answer(page, siteMessage, message);
    await page.goto('/a-propos');
    await expect(banner(message.messageFR)).toBeVisible();
    const { violations } = await new AxeBuilder({ page }).include('[data-live="message"]').analyze();
    expect(violations.map(({ id }) => id)).toEqual([]);

    await page.getByRole('button', { name: 'Fermer ce message' }).click();
    await expect(banner(message.messageFR)).toBeHidden();
    const answered = page.waitForResponse(`**${siteMessage}`);
    await page.goto('/about');
    await (await answered).finished();
    await expect(banner(message.messageEN)).toBeHidden();

    await answer(page, siteMessage, { ...message, key: 'another', messageEN: 'Another invented message.' });
    await page.goto('/about');
    await expect(banner('Another invented message.')).toBeVisible();
});
