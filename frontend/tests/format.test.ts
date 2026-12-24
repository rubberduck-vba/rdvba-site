import assert from 'node:assert/strict';
import { test } from 'node:test';
import { formatDay, formatSize } from '../src/format.ts';

const plain = (text: string) => text.replace(/\s/g, ' ');

test('a size is in the unit and the language of the reader', () => {
    assert.equal(plain(formatSize(12_345_678, 'en')), '12.3 MB');
    assert.equal(plain(formatSize(12_345_678, 'fr')), '12,3 Mo');
    assert.equal(plain(formatSize(4_000, 'en')), '4 kB');
    assert.equal(plain(formatSize(2_500_000_000, 'fr')), '2,5 Go');
    assert.equal(plain(formatSize(512, 'en')), '0.5 kB');
});

test('a release\'s day is the one of the database, wherever the reader is', () => {
    assert.equal(formatDay('2026-02-01T00:00:00Z', 'en', 'UTC'), 'February 1, 2026');
    assert.equal(formatDay('2026-02-01T00:00:00Z', 'fr', 'UTC'), '1 février 2026');
});
