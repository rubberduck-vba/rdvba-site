// Reads what `npm run build` wrote in dist/.
import assert from 'node:assert/strict';
import { readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import { test } from 'node:test';
import { gzipSync } from 'node:zlib';
import { fileOf, languages, pageNamed, pages } from '../pages.ts';
import { site } from '../src/company.ts';
import { draftsIn } from '../src/drafts.ts';
import { picturesOf, policyProblems, tagsOf } from '../src/policy.ts';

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

test('each address tells search engines what it is, and where its other language is', () => {
    for (const page of pages) {
        for (const language of languages) {
            for (const address of page.addresses[language]) {
                const html = files.get(fileOf(address))!.toString('utf8');
                const tags = tagsOf(html);
                const link = (rel: string, hreflang?: string) => tags.find(({ name, attributes }) =>
                    name === 'link' && attributes.get('rel') === rel && attributes.get('hreflang') === hreflang)?.attributes.get('href');
                const meta = (name: string) => tags.find(({ attributes }) =>
                    attributes.get('name') === name || attributes.get('property') === name)?.attributes.get('content');

                assert.match(html, /<title>[^<]{3,} \| rubberduckvba\.ca<\/title>/, address);
                assert.ok(meta('description'), `${address} has no description`);
                assert.equal(link('canonical'), site + page.addresses[language][0], address);
                for (const each of languages) assert.equal(link('alternate', each), site + page.addresses[each][0], address);
                assert.equal(meta('robots'), undefined, address);
                assert.ok(resolve(meta('og:image')!.slice(site.length)), `${address} has no preview image`);
            }
        }
    }
});

test('the site map has the main address of each page, and robots.txt gives its address', () => {
    const listed = pages.flatMap(page => languages.map(language => site + page.addresses[language][0]));
    const map = files.get('sitemap.xml')!.toString('utf8');
    assert.deepEqual([...map.matchAll(/<loc>(.*?)<\/loc>/g)].map(match => match[1]).sort(), listed.sort());
    assert.match(files.get('robots.txt')!.toString('utf8'), new RegExp(`^Sitemap: ${site}/sitemap\\.xml\r?$`, 'm'));
});

test('the contact page has the company\'s legal name, number and addresses, in both languages', () => {
    const emails = { fr: 'confidentialite@rubberduckvba.ca', en: 'privacy@rubberduckvba.ca' };
    for (const language of languages) {
        for (const address of pageNamed('contact').addresses[language]) {
            const main = /<main[\s\S]*<\/main>/.exec(files.get(fileOf(address))!.toString('utf8').replaceAll('&#x27;', '\''))![0];
            for (const detail of [
                '9562-7303 Québec inc.', '275-1055 RUE LUCIEN-L\'ALLIER', 'MONTREAL, QC H3G 3C4',
                'admin@rubberduckvba.ca', 'support@rubberduckvba.ca', emails[language],
            ]) assert.ok(main.includes(detail), `${address}: ${detail}`);
        }
    }
});

test('each page has one main title, and skips no level of heading', () => {
    for (const { name, html } of htmlFiles) {
        const levels = tagsOf(html).flatMap(tag => /^h[1-6]$/.test(tag.name) ? [Number(tag.name[1])] : []);
        assert.equal(levels.filter(level => level === 1).length, 1, name);
        levels.forEach((level, index) => assert.ok(level <= (levels[index - 1] ?? 0) + 1, `${name}: h${level} after h${levels[index - 1]}`));
    }
});

test('a page whose text is a draft has the mark that a production build looks for', () => {
    const folder = join(import.meta.dirname, '../src/texts');
    const texts = new Map(readdirSync(folder).map(name => [name, readFileSync(join(folder, name), 'utf8')]));
    const drafts = draftsIn(new Map(htmlFiles.map(({ name, html }) => [name, html])));
    for (const name of ['privacy', 'terms'] as const) {
        for (const language of languages) {
            const isDraft = draftsIn(texts).includes(`${name}.${language}.html`);
            for (const address of pageNamed(name).addresses[language]) assert.equal(drafts.includes(fileOf(address)), isDraft, address);
        }
    }
});

test('no page leads to an account or to the shop, or promises one', () => {
    for (const { name, html } of htmlFiles) {
        assert.doesNotMatch(html, /href="\/(?:profile?|signin|marche|marketplace)\b/, name);
        assert.doesNotMatch(html, /\b(?:boutique|shop|sign in|se connecter|coming soon|bientôt)\b/i, name);
    }
});

test('the security policy blocks nothing', () => {
    for (const { name, html } of htmlFiles) assert.deepEqual(policyProblems(html), [], name);
});

test('no link or file of the site is missing', () => {
    const missing = htmlFiles.flatMap(({ name, html }) => {
        const tags = tagsOf(html);
        const ids = new Set(tags.map(tag => tag.attributes.get('id')));
        return tags.flatMap(({ name: tag, attributes }) => [attributes.get('href'), ...picturesOf(attributes)]
            .filter(address => address !== undefined)
            .filter(address => own(address) ? !resolve(address)
                : address.startsWith('#') ? !ids.has(address.slice(1))
                : !/^(?:https:|mailto:)/.test(address))
            .map(address => `${name}: <${tag}> ${address}`));
    });
    assert.deepEqual(missing, []);
});

test('the logo at the foot of a page is the blue one, in both themes', () => {
    for (const { name, html } of htmlFiles) {
        const images = tagsOf(html.slice(html.indexOf('<footer'))).filter(tag => tag.name === 'img');
        assert.deepEqual(images.map(tag => tag.attributes.get('src')), ['/images/vector-ducky.svg'], name);
        assert.equal(images[0]!.attributes.get('class'), undefined, name);
    }
    assert.match(files.get('images/vector-ducky.svg')!.toString('utf8'), /#5f8dd3/);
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
        const images = [...new Set(tags.filter(tag => tag.name === 'img').flatMap(tag => picturesOf(tag.attributes)))]
            .map(address => resolve(address!)!);
        assert.ok(scripts > 0 && scripts <= limits.scripts, `${name}: ${scripts} bytes of scripts`);
        assert.ok(styles > 0 && styles <= limits.styles, `${name}: ${styles} bytes of styles`);
        for (const image of images) assert.ok(weigh(image) <= limits.image, `${image}: ${weigh(image)} bytes`);
        const page = weigh(name) + scripts + styles + sum(images);
        assert.ok(page <= limits.page, `${name}: ${page} bytes in all`);
        if (name === 'index.html') t.diagnostic(`home page, compressed: scripts ${scripts}, styles ${styles}, page ${page} bytes`);
    }
});
