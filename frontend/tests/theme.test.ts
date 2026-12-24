import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { test } from 'node:test';
import { runInNewContext } from 'node:vm';
import { defaultTheme, toggleTheme } from '../src/theme.ts';

const script = readFileSync(join(import.meta.dirname, '../public/head.js'), 'utf8');

/** A page's globals, for the script that runs before the page is drawn and for the button. */
const newPage = (stored: Map<string, string>) => ({
    document: { documentElement: { dataset: {} as Record<string, string> }, referrer: '' },
    localStorage: {
        getItem: (key: string) => stored.get(key) ?? null,
        setItem: (key: string, value: string) => { stored.set(key, value); },
    },
    location: { pathname: '/about' },
    addEventListener() {},
});

test('the next page is drawn with the theme that the button chose', () => {
    const stored = new Map<string, string>();
    const open = () => {
        const page = newPage(stored);
        runInNewContext(script, page);
        Object.assign(globalThis, { document: page.document, localStorage: page.localStorage });
        return page.document.documentElement.dataset;
    };

    assert.equal(open().bsTheme, defaultTheme);
    for (const chosen of ['dark', 'light']) {
        const { dataset } = document.documentElement;
        toggleTheme();
        assert.equal(dataset.bsTheme, chosen);
        assert.equal(open().bsTheme, chosen);
    }
});
