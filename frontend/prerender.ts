import { mkdir, readFile, rm, writeFile } from 'node:fs/promises';
import { dirname, join } from 'node:path';
import { text } from 'node:stream/consumers';
import { createElement } from 'react';
import { prerenderToNodeStream } from 'react-dom/static';
import type { Manifest } from 'vite';
import { fileOf, languages, pages } from './pages.ts';
import { site } from './src/company.ts';
import { type Assets, Document, type DocumentProps } from './src/Document.tsx';
import { NotFound, notFoundTitle } from './src/pages/NotFound.tsx';
import { components } from './src/pages/index.tsx';
import { policyProblems } from './src/policy.ts';

const folder = 'dist';

async function readAssets(): Promise<Assets> {
    const manifest = JSON.parse(await readFile(join(folder, '.vite/manifest.json'), 'utf8')) as Manifest;
    const entry = manifest['src/client.tsx'];
    if (!entry) throw new Error('The browser\'s build has no src/client.tsx.');
    const chunks = new Set([entry]);
    for (const chunk of chunks) {
        for (const name of chunk.imports ?? []) chunks.add(manifest[name]!);
    }
    return {
        script: `/${entry.file}`,
        imports: [...chunks].filter(chunk => chunk !== entry).map(chunk => `/${chunk.file}`),
        styles: [...chunks].flatMap(chunk => chunk.css ?? []).map(file => `/${file}`),
    };
}

async function render(props: DocumentProps): Promise<string> {
    const { prelude } = await prerenderToNodeStream(createElement(Document, props), {
        onError(error) { throw error; },
    });
    return text(prelude);
}

async function write(file: string, html: string) {
    const problems = policyProblems(html);
    if (problems.length > 0) throw new Error(`${file}: the security policy blocks ${problems.join(', ')}.`);
    const path = join(folder, file);
    await mkdir(dirname(path), { recursive: true });
    await writeFile(path, html);
}

/** Each listed page, by its main address in each language. */
function sitemap(): string {
    const locations = pages.filter(page => !page.unlisted)
        .flatMap(page => languages.map(language => `  <url><loc>${site}${page.addresses[language][0]}</loc></url>`));
    return [
        '<?xml version="1.0" encoding="UTF-8"?>',
        '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">', ...locations, '</urlset>', '',
    ].join('\n');
}

const assets = await readAssets();
for (const page of pages) {
    for (const language of languages) {
        const html = await render({
            language, page, assets,
            title: (page.headline ?? page.title)[language],
            description: page.description[language],
            children: createElement(components[page.name], { page, language }),
        });
        for (const address of page.addresses[language]) await write(fileOf(address), html);
    }
}
await write('404.html', await render({ language: 'fr', assets, title: notFoundTitle, children: createElement(NotFound) }));
await writeFile(join(folder, 'sitemap.xml'), sitemap());
// Only this script needs the list of the built files.
await rm(join(folder, '.vite'), { recursive: true });
