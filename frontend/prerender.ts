import { mkdir, readFile, rm, writeFile } from 'node:fs/promises';
import { dirname, join } from 'node:path';
import { text } from 'node:stream/consumers';
import { createElement } from 'react';
import { prerenderToNodeStream } from 'react-dom/static';
import type { Manifest } from 'vite';
import { fileOf, languages, pages, urlOf } from './pages.ts';
import { Document, type DocumentProps } from './src/Document.tsx';
import { draftsIn } from './src/drafts.ts';
import type { Assets } from './src/Head.tsx';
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

/** Stops the build before a page is written. Production takes no text that is still a draft. */
function check(files: ReadonlyMap<string, string>, forProduction: boolean) {
    for (const [file, html] of files) {
        const problems = policyProblems(html);
        if (problems.length > 0) throw new Error(`${file}: the security policy blocks ${problems.join(', ')}.`);
    }
    const drafts = draftsIn(files);
    if (forProduction && drafts.length > 0) throw new Error(`Production takes no draft: ${drafts.join(', ')}.`);
}

async function write(file: string, html: string) {
    const path = join(folder, file);
    await mkdir(dirname(path), { recursive: true });
    await writeFile(path, html);
}

/** Each page, by its main address in each language. */
function sitemap(): string {
    const locations = pages.flatMap(page => languages.map(language => `  <url><loc>${urlOf(page, language)}</loc></url>`));
    return [
        '<?xml version="1.0" encoding="UTF-8"?>',
        '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">', ...locations, '</urlset>', '',
    ].join('\n');
}

const assets = await readAssets();
const files = new Map<string, string>();
for (const page of pages) {
    for (const language of languages) {
        const html = await render({ language, page, assets });
        for (const address of page.addresses[language]) files.set(fileOf(address), html);
    }
}
files.set('404.html', await render({ language: 'fr', assets }));
check(files, process.argv.includes('--production'));
for (const [file, html] of files) await write(file, html);
await writeFile(join(folder, 'sitemap.xml'), sitemap());
// Only this script needs the list of the built files.
await rm(join(folder, '.vite'), { recursive: true });
