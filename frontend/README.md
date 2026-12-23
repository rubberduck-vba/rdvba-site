# Front end

The pages of the site, in React and TypeScript. The build writes each page to an HTML file, in French and in English.

```bash
npm ci --ignore-scripts
npm run build     # writes dist/
npm test          # the page list, and the built files
npm run preview   # serves dist/ on http://localhost:4173, with the site's security policy
```

`npm run test:browser` opens each built page in Chromium: `npx playwright install chromium` downloads it once.

| | |
|---|---|
| `pages.ts` | Every page: its addresses, title and description in both languages |
| `prerender.ts` | Writes the pages |
| `src/pages/` | What each page shows |
| `src/live.ts` | The parts that run in the browser. The rest of a page is HTML only |
| `src/policy.ts` | What the security policy would block. The build stops on it: no inline script, no `style` attribute, nothing from another site |
| `public/head.js` | Sets the theme before the page is drawn |

Node 22.18 or later is needed.
