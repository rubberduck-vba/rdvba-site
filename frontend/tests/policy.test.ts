import assert from 'node:assert/strict';
import { test } from 'node:test';
import { policyProblems } from '../src/policy.ts';

const blocked = {
    'an inline script': '<script>go()</script>',
    'an inline module': '<script type="module">go()</script>',
    'a style element': '<style>p { color: red }</style>',
    'a style attribute': '<p style="color: red">a</p>',
    'a style attribute after a > in a value': '<p title="a > b" style=\'color: red\'>a</p>',
    'an event attribute': '<button onclick="go()">a</button>',
    'a javascript: address': '<a href="javascript:go()">a</a>',
    'an image from elsewhere': '<img src="https://example.com/a.png">',
    'a second picture of a srcset from elsewhere': '<img src="/a.png" srcset="/a.png 1x, https://example.com/b.png 2x">',
    'a preloaded picture from elsewhere': '<link rel="preload" as="image" imagesrcset="/a.png 1x, https://example.com/b.png 2x">',
    'a script from elsewhere': '<script src="//example.com/a.js"></script>',
    'styles from elsewhere': '<link rel="stylesheet" href="https://example.com/a.css">',
};

for (const [name, html] of Object.entries(blocked)) {
    test(`the policy blocks ${name}`, () => assert.equal(policyProblems(html).length, 1));
}

test('the policy allows the site\'s own files, links to elsewhere, data blocks, and texts about all this', () => {
    assert.deepEqual(policyProblems(`
        <!-- <script>go()</script> -->
        <script src="/head.js"></script>
        <script type="application/ld+json">{"name":"a"}</script>
        <link rel="canonical" href="https://rubberduckvba.ca/about">
        <img src="/images/a.png" alt="">
        <a href="https://example.com/">a</a>
        <p>style="color: red" onclick="go()"</p>`), []);
});
