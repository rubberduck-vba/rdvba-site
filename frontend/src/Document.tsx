import type { ReactNode } from 'react';
import { type Language, languages, type Page, pageNamed } from '../pages.ts';
import { company, site } from './company.ts';
import { Footer } from './parts/Footer.tsx';
import { Header } from './parts/Header.tsx';
import { defaultTheme } from './theme.ts';

const texts = { skip: { fr: 'Aller au contenu', en: 'Skip to the content' } };

/** The files of the browser's build, by their addresses. */
export interface Assets {
    script: string;
    /** What the script imports at once. */
    imports: readonly string[];
    styles: readonly string[];
}

export interface DocumentProps {
    language: Language;
    /** The page; none for an unknown address. */
    page?: Page;
    title: string;
    description?: string;
    assets: Assets;
    children: ReactNode;
}

const preview = {
    address: `${site}/images/share-preview.png`,
    alt: { fr: 'Canard bleu et « rubberduckvba.ca »', en: 'Blue duck and "rubberduckvba.ca"' },
};

const locales = { fr: 'fr_CA', en: 'en_CA' };

// JSON inside a script element: a "<" would let a text close the element.
const companyJson = JSON.stringify(company).replaceAll('<', '\\u003c');

export function Document({ language, page, title, description, assets, children }: DocumentProps) {
    const other = language === 'fr' ? 'en' : 'fr';
    return (
        <html lang={language} data-bs-theme={defaultTheme}>
            <head>
                <meta charSet="utf-8" />
                <meta name="viewport" content="width=device-width, initial-scale=1" />
                <title>{`${title} | rubberduckvba.ca`}</title>
                {description && <meta name="description" content={description} />}
                {/* head.js asks which page led here, so the policy is stated. */}
                <meta name="referrer" content="strict-origin-when-cross-origin" />
                {(!page || page.unlisted) && <meta name="robots" content="noindex" />}
                {page && <link rel="canonical" href={site + page.addresses[language][0]} />}
                {page && languages.map(each =>
                    <link key={each} rel="alternate" hrefLang={each} href={site + page.addresses[each][0]} />)}
                <link rel="icon" href="/images/favicon.ico" />
                {page && (
                    <>
                        <meta property="og:type" content="website" />
                        <meta property="og:site_name" content="rubberduckvba.ca" />
                        <meta property="og:title" content={title} />
                        <meta property="og:description" content={description} />
                        <meta property="og:url" content={site + page.addresses[language][0]} />
                        <meta property="og:locale" content={locales[language]} />
                        <meta property="og:locale:alternate" content={locales[other]} />
                        <meta property="og:image" content={preview.address} />
                        <meta property="og:image:width" content="1200" />
                        <meta property="og:image:height" content="630" />
                        <meta property="og:image:alt" content={preview.alt[language]} />
                        <meta name="twitter:card" content="summary_large_image" />
                    </>
                )}
                <script src="/head.js" />
                {assets.styles.map(href => <link key={href} rel="stylesheet" href={href} />)}
                {assets.imports.map(href => <link key={href} rel="modulepreload" href={href} />)}
                <script type="module" src={assets.script} />
                <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: companyJson }} />
            </head>
            <body>
                <a className="skip-link visually-hidden-focusable" href="#content">{texts.skip[language]}</a>
                <Header language={language} current={page?.name} otherAddress={(page ?? pageNamed('home')).addresses[other][0]} />
                <div className="d-flex">
                    <div className="side-strip d-none d-md-block" />
                    <main id="content" tabIndex={-1} className="col-12 col-md-10 my-2 px-2">{children}</main>
                    <div className="side-strip d-none d-md-block" />
                </div>
                <Footer language={language} />
            </body>
        </html>
    );
}
