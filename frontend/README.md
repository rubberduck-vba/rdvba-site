# Front end

The pages of the site, in React and TypeScript. The build writes each page to an HTML file, in French and in English.

```bash
npm ci --ignore-scripts
npm run build     # writes dist/
npm test          # the page list, and the built files
npm run preview   # serves dist/ on http://localhost:4173, with the response headers of [`deploy/appsettings.json`](../deploy/appsettings.json) and invented answers of the backend
```

`npm run test:browser` opens each built page in Chromium: `npx playwright install chromium` downloads it once.

`npm run build -- --production` stops, before it writes a page, when the text of one is a draft: a file of `src/texts/` that starts with `<!-- draft -->`. The mark stays in the built page.

| | |
|---|---|
| `pages.ts` | Every page: its addresses, title and description in both languages |
| `prerender.ts` | Writes the pages, and the site map for search engines |
| `src/pages/` | What each page shows, and its icon |
| `src/parts/` | The components the pages share |
| `src/language.ts` | The language of the page: a component asks for it with `useText` or `useLanguage` |
| `src/theme.ts` | The light and the dark theme |
| `src/texts/` | The texts of the pages, in both languages. The French ones have a no-break space before a colon and inside « » |
| `src/icons/` | The icons, from Font Awesome Free |
| `src/live.ts` | The parts that run in the browser. The rest of a page is HTML only |
| `src/api.ts` | What those parts ask the backend, and the shape of each answer. Its texts are shown as text, never as HTML |
| `tests/answers.ts` | Invented answers, for the tests and the preview |
| `src/policy.ts` | What the security policy would block. The build stops on it: no inline script, no `style` attribute, nothing from another site |
| `public/head.js` | Sets the theme before the page is drawn |

Node 22.18 or later is needed.
