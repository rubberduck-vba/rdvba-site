import { languages, otherLanguage, type Page, urlOf } from '../pages.ts';
import { company, site, siteName } from './company.ts';
import { useLanguage, useText } from './language.ts';
import { notFoundTitle } from './pages/NotFound.tsx';

/** The files of the browser's build, by their addresses. */
export interface Assets {
    script: string;
    /** What the script imports at once. */
    imports: readonly string[];
    styles: readonly string[];
}

const preview = {
    address: `${site}/images/share-preview.png`,
    alt: { fr: 'Canard bleu et « rubberduckvba.ca »', en: 'Blue duck and "rubberduckvba.ca"' },
};

const locales = { fr: 'fr_CA', en: 'en_CA' };

// JSON inside a script element: a "<" would let a text close the element.
const companyJson = JSON.stringify(company).replaceAll('<', '\\u003c');

/** What a shared link to the page shows. */
function SharePreview({ page, title }: { page: Page; title: string }) {
    const language = useLanguage();
    return (
        <>
            <meta property="og:type" content="website" />
            <meta property="og:site_name" content={siteName} />
            <meta property="og:title" content={title} />
            <meta property="og:description" content={page.description[language]} />
            <meta property="og:url" content={urlOf(page, language)} />
            <meta property="og:locale" content={locales[language]} />
            <meta property="og:locale:alternate" content={locales[otherLanguage(language)]} />
            <meta property="og:image" content={preview.address} />
            <meta property="og:image:width" content="1200" />
            <meta property="og:image:height" content="630" />
            <meta property="og:image:alt" content={preview.alt[language]} />
            <meta name="twitter:card" content="summary_large_image" />
        </>
    );
}

/** The head of a page; `page` is none for an unknown address. */
export function Head({ page, assets }: { page?: Page; assets: Assets }) {
    const language = useLanguage();
    const text = useText();
    const title = page ? text(page.headline ?? page.title) : notFoundTitle;
    return (
        <head>
            <meta charSet="utf-8" />
            <meta name="viewport" content="width=device-width, initial-scale=1" />
            <title>{`${title} | ${siteName}`}</title>
            {page && <meta name="description" content={text(page.description)} />}
            {/* head.js asks which page led here, so the policy is stated. */}
            <meta name="referrer" content="strict-origin-when-cross-origin" />
            {(!page || page.unlisted) && <meta name="robots" content="noindex" />}
            {page && <link rel="canonical" href={urlOf(page, language)} />}
            {page && languages.map(each => <link key={each} rel="alternate" hrefLang={each} href={urlOf(page, each)} />)}
            <link rel="icon" href="/images/favicon.ico" />
            {page && <SharePreview page={page} title={title} />}
            <script src="/head.js" />
            {assets.styles.map(href => <link key={href} rel="stylesheet" href={href} />)}
            {assets.imports.map(href => <link key={href} rel="modulepreload" href={href} />)}
            <script type="module" src={assets.script} />
            <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: companyJson }} />
        </head>
    );
}
