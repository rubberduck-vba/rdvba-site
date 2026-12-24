import assert from 'node:assert/strict';
import { test } from 'node:test';
import { fileOf, languages, pages } from '../pages.ts';

// The addresses the site has published, and their language. Links to them are out there: none may go. The account's page,
// /profil and /profile, is not here: there are no accounts, so it is a 404.
const published = {
    fr: [
        '/', '/accueil', '/a-propos', '/telechargements', '/telechargements/rdcore', '/telechargements/rubberduck-v2-x',
        '/telechargements/rubberduck-style guide', '/telechargements/archives', '/actualites', '/confidentialite',
        '/politique-confidentialite', '/conditions', '/feuille-de-route', '/foire-aux-questions', '/nous-joindre', '/marche',
    ],
    en: [
        '/home', '/about', '/downloads', '/downloads/rdcore', '/downloads/rubberduck-v2-x', '/downloads/rubberduck-style guide',
        '/downloads/archives', '/news', '/privacy', '/privacy-policy', '/tos', '/roadmap', '/faq', '/contact', '/contact-us',
        '/marketplace',
    ],
};

test('every published address is a page, in its language', () => {
    for (const language of languages) {
        const listed = new Set(pages.flatMap(page => page.addresses[language]));
        assert.deepEqual(published[language].filter(address => !listed.has(address)), []);
    }
});

test('every page has an address in both languages', () => {
    for (const page of pages) {
        for (const language of languages) assert.match(page.addresses[language][0], /^\//, `${page.name}, ${language}`);
    }
});

test('no two pages share an address, or a file on a disk that ignores case', () => {
    const files = pages.flatMap(page => languages.flatMap(language => page.addresses[language])).map(address => fileOf(address).toLowerCase());
    assert.deepEqual(files.filter((file, index) => files.indexOf(file) !== index), []);
});
