// Serves dist/ the way the site's host does: an address without an extension finds its .html file, an unknown one gets
// 404.html with the status 404, and every answer has the response headers of deploy/appsettings.json. What is under /api is invented.
import { readFile } from 'node:fs/promises';
import { createServer } from 'node:http';
import { extname, join, normalize, sep } from 'node:path';
import { fileOf } from '../pages.ts';
import { answers } from './answers.ts';

const folder = join(import.meta.dirname, '../dist');
const port = Number(process.env.PORT ?? 4173);
const settings = JSON.parse(await readFile(join(import.meta.dirname, '../../deploy/appsettings.json'), 'utf8')) as
    { RDWeb: { ResponseHeaders: Record<string, string> } };
const headers = Object.entries(settings.RDWeb.ResponseHeaders);
const types: Record<string, string> = {
    '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.css': 'text/css', '.svg': 'image/svg+xml',
    '.png': 'image/png', '.webp': 'image/webp', '.ico': 'image/x-icon', '.xml': 'application/xml', '.txt': 'text/plain',
};

async function find(address: string): Promise<{ name: string; body: Buffer } | undefined> {
    for (const name of [address.slice(1), fileOf(address)]) {
        const path = normalize(join(folder, name));
        if (!path.startsWith(folder + sep)) continue;
        const body = await readFile(path).catch(() => undefined);
        if (body) return { name, body };
    }
}

createServer(async (request, response) => {
    for (const [name, value] of headers) response.setHeader(name, value);
    response.setHeader('Cache-Control', 'no-cache');
    let address: string;
    try {
        address = decodeURIComponent(new URL(request.url ?? '/', 'http://localhost').pathname);
    } catch {
        response.writeHead(400).end();
        return;
    }
    if (address.startsWith('/api/')) {
        const answer = answers[address];
        response.writeHead(answer ? 200 : address in answers ? 204 : 404, { 'Content-Type': 'application/json' });
        response.end(answer ? JSON.stringify(answer) : undefined);
        return;
    }
    const found = await find(address);
    const answer = found ?? await find('/404');
    response.writeHead(found ? 200 : 404, { 'Content-Type': types[extname(answer?.name ?? '')] ?? 'application/octet-stream' });
    response.end(answer?.body);
}).listen(port, '127.0.0.1', () => console.log(`http://localhost:${port}`));
