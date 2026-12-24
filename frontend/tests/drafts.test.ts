import assert from 'node:assert/strict';
import { test } from 'node:test';
import { draftsIn } from '../src/drafts.ts';

test('a page with the mark is a draft, and one that only speaks of drafts is not', () => {
    assert.deepEqual(draftsIn(new Map([
        ['terms.html', '<main><div><!-- draft -->\n<p>a</p></div></main>'],
        ['about.html', '<main><p>A draft.</p></main>'],
    ])), ['terms.html']);
});
