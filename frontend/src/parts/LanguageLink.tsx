import { addressOf, otherLanguage, type Page, pageNamed } from '../../pages.ts';
import { useLanguage } from '../language.ts';

const names = { fr: 'Français', en: 'English' };

/** A link to the same page in the other language. `public/head.js` keeps the choice. */
export function LanguageLink({ page = pageNamed('home') }: { page?: Page }) {
    const other = otherLanguage(useLanguage());
    return (
        <a
            className="btn btn-sm btn-outline-secondary language-link"
            href={addressOf(page, other)} hrefLang={other} lang={other} data-language={other}
        >
            {names[other]}
        </a>
    );
}
