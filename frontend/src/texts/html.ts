import type { Language } from '../../pages.ts';

export type HtmlName = 'about' | 'contact' | 'faq' | 'features' | 'legacy-features' | 'privacy' | 'roadmap' | 'terms';

const files = import.meta.glob<string>('./*.html', { eager: true, query: '?raw', import: 'default' });

/** The text of `<name>.<language>.html`, in this folder. The build stops when there is none. */
export function htmlOf(name: HtmlName, language: Language): string {
    const html = files[`./${name}.${language}.html`];
    if (html === undefined) throw new Error(`src/texts/ has no ${name}.${language}.html.`);
    return html;
}
