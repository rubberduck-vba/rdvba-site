// Reads what `npm run build` wrote in dist/.
import assert from 'node:assert/strict';
import { readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import { test } from 'node:test';
import { gzipSync } from 'node:zlib';
import { fileOf, languages, pages } from '../pages.ts';
import { policyProblems, tagsOf } from '../src/policy.ts';

const folder = join(import.meta.dirname, '../dist');
const files = new Map(readdirSync(folder, { recursive: true, withFileTypes: true })
    .filter(entry => entry.isFile())
    .map(entry => join(entry.parentPath, entry.name))
    .map(path => [path.slice(folder.length + 1).replaceAll('\\', '/'), readFileSync(path)]));
const htmlFiles = [...files].filter(([name]) => name.endsWith('.html')).map(([name, bytes]) => ({ name, html: bytes.toString('utf8') }));

const own = (address: string | undefined) => address !== undefined && /^\/(?!\/)/.test(address);

/** The file an address of the site gives, or undefined. */
function resolve(address: string): string | undefined {
    const path = decodeURIComponent(address.split(/[?#]/)[0]!);
    return [path.slice(1), fileOf(path)].find(name => files.has(name));
}

test('every address has its file, in its language', () => {
    for (const page of pages) {
        for (const language of languages) {
            for (const address of page.addresses[language]) {
                const html = files.get(fileOf(address))?.toString('utf8') ?? '';
                assert.equal(tagsOf(html).find(tag => tag.name === 'html')?.attributes.get('lang'), language, address);
            }
        }
    }
    assert.ok(files.has('404.html'));
});

test('the security policy blocks nothing', () => {
    for (const { name, html } of htmlFiles) assert.deepEqual(policyProblems(html), [], name);
});

test('no link or file of the site is missing', () => {
    const missing = htmlFiles.flatMap(({ name, html }) => {
        const tags = tagsOf(html);
        const ids = new Set(tags.map(tag => tag.attributes.get('id')));
        return tags.flatMap(({ name: tag, attributes }) => [attributes.get('href'), attributes.get('src')]
            .filter(address => address !== undefined)
            .filter(address => own(address) ? !resolve(address)
                : address.startsWith('#') ? !ids.has(address.slice(1))
                : !/^(?:https:|mailto:)/.test(address))
            .map(address => `${name}: <${tag}> ${address}`));
    });
    assert.deepEqual(missing, []);
});

test('the weights are under their limits', t => {
    const kilobyte = 1024;
    const limits = { scripts: 100 * kilobyte, styles: 40 * kilobyte, image: 150 * kilobyte, page: 600 * kilobyte };
    const weigh = (name: string) => /\.(?:png|jpe?g|webp|avif|gif|ico)$/.test(name) ? files.get(name)!.length : gzipSync(files.get(name)!).length;
    const sum = (names: string[]) => names.reduce((total, name) => total + weigh(name), 0);

    for (const { name } of htmlFiles) {
        const tags = tagsOf(files.get(name)!.toString('utf8'));
        const loaded = (...keys: [string, string, string?][]) => [...new Set(keys.flatMap(([tag, attribute, rel]) => tags
            .filter(found => found.name === tag && (rel === undefined || found.attributes.get('rel') === rel))
            .map(found => found.attributes.get(attribute))
            .filter(address => address !== undefined && own(address))
            .map(address => resolve(address!)!)))];

        const scripts = sum(loaded(['script', 'src'], ['link', 'href', 'modulepreload']));
        const styles = sum(loaded(['link', 'href', 'stylesheet']));
        const images = loaded(['img', 'src']);
        assert.ok(scripts > 0 && scripts <= limits.scripts, `${name}: ${scripts} bytes of scripts`);
        assert.ok(styles > 0 && styles <= limits.styles, `${name}: ${styles} bytes of styles`);
        for (const image of images) assert.ok(weigh(image) <= limits.image, `${image}: ${weigh(image)} bytes`);
        const page = weigh(name) + scripts + styles + sum(images);
        assert.ok(page <= limits.page, `${name}: ${page} bytes in all`);
        if (name === 'index.html') t.diagnostic(`home page, compressed: scripts ${scripts}, styles ${styles}, page ${page} bytes`);
    }
});
