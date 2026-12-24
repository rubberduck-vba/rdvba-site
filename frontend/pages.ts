import { company, site } from './src/company.ts';

export type Language = 'fr' | 'en';

export const languages: readonly Language[] = ['fr', 'en'];

export const otherLanguage = (language: Language): Language => (language === 'fr' ? 'en' : 'fr');

/** A text of the site. The type requires both languages. */
export type Text = Readonly<Record<Language, string>>;

export type PageName =
    | 'home' | 'about' | 'downloads' | 'marketplace' | 'news' | 'privacy' | 'terms' | 'roadmap' | 'faq' | 'contact'
    | 'profile';

/**
 * One page. The first address of a language is its main one; the others are copies that name it as canonical.
 */
export interface Page {
    readonly name: PageName;
    readonly title: Text;
    readonly description: Text;
    /** The title of the browser's tab and of a search result, where the page's name says too little. */
    readonly headline?: Text;
    readonly addresses: Readonly<Record<Language, readonly [string, ...string[]]>>;
    /** Which download category is open. */
    readonly category?: string;
    /** Kept out of search engines. */
    readonly unlisted?: boolean;
}

const downloads = {
    name: 'downloads',
    title: { fr: 'Téléchargements', en: 'Downloads' },
    description: {
        fr: 'Les versions de RDCore et de Rubberduck, et leurs documents.',
        en: 'The releases of RDCore and Rubberduck, and their documents.',
    },
} as const;

// A category's other addresses are copies of the first one.
const category = (name: string, ...copies: string[]): Page => ({
    ...downloads,
    category: name,
    addresses: {
        fr: [`/telechargements/${name}`, ...copies.map(copy => `/telechargements/${copy}`)],
        en: [`/downloads/${name}`, ...copies.map(copy => `/downloads/${copy}`)],
    },
});

/** Every page the build writes. */
export const pages: readonly Page[] = [
    {
        name: 'home',
        title: { fr: 'Accueil', en: 'Home' },
        description: {
            fr: 'RDCore exécute le code VBA hors de l\'éditeur Visual Basic, et Rubberduck outille l\'éditeur. Les deux sont gratuits et à code source ouvert.',
            en: 'RDCore runs VBA code outside the Visual Basic Editor, and Rubberduck adds tools to the editor. Both are free and open source.',
        },
        headline: { fr: 'RDCore et Rubberduck, pour VBA', en: 'RDCore and Rubberduck, for VBA' },
        addresses: { fr: ['/', '/accueil'], en: ['/home'] },
    },
    {
        name: 'news',
        title: { fr: 'Actualités', en: 'News' },
        description: { fr: 'Les articles récents du blogue.', en: 'Recent posts from the blog.' },
        addresses: { fr: ['/actualites'], en: ['/news'] },
    },
    { ...downloads, addresses: { fr: ['/telechargements'], en: ['/downloads'] } },
    category('rdcore'),
    category('rubberduck-v2-x'),
    // The address with a space is the one that was published first.
    category('rubberduck-style-guide', 'rubberduck-style guide'),
    category('archives'),
    {
        name: 'marketplace',
        title: { fr: 'Boutique', en: 'Shop' },
        description: { fr: 'Les extensions de la plateforme.', en: 'The platform\'s extensions.' },
        addresses: { fr: ['/marche'], en: ['/marketplace'] },
    },
    {
        name: 'profile',
        title: { fr: 'Compte', en: 'Account' },
        description: { fr: 'Votre profil et vos consentements.', en: 'Your profile and your consents.' },
        addresses: { fr: ['/profil'], en: ['/profile'] },
        unlisted: true,
    },
    {
        name: 'about',
        title: { fr: 'À propos', en: 'About' },
        description: {
            fr: 'Rubberduck, RDCore, la société qui maintient RDCore, et ce qui fait fonctionner ce site.',
            en: 'Rubberduck, RDCore, the company that maintains RDCore, and what runs this site.',
        },
        addresses: { fr: ['/a-propos'], en: ['/about'] },
    },
    {
        name: 'faq',
        title: { fr: 'Foire aux questions', en: 'Frequently asked questions' },
        description: {
            fr: 'Ce que coûte RDCore, où il fonctionne, par où commencer, et ce que veut dire « Vivat Cucumis ».',
            en: 'What RDCore costs, where it works, how to start, and what "Vivat Cucumis" means.',
        },
        addresses: { fr: ['/foire-aux-questions'], en: ['/faq'] },
    },
    {
        name: 'roadmap',
        title: { fr: 'Feuille de route', en: 'Roadmap' },
        description: {
            fr: 'Ce que RDCore fait dans sa version alpha, et ce qui viendra avant la bêta.',
            en: 'What RDCore does in its alpha, and what comes before the beta.',
        },
        addresses: { fr: ['/feuille-de-route'], en: ['/roadmap'] },
    },
    {
        name: 'privacy',
        title: { fr: 'Politique de confidentialité', en: 'Privacy policy' },
        description: {
            fr: 'Les renseignements que le site recueille, et leur utilisation.',
            en: 'The information the site collects, and how it is used.',
        },
        addresses: { fr: ['/confidentialite', '/politique-confidentialite'], en: ['/privacy', '/privacy-policy'] },
    },
    {
        name: 'terms',
        title: { fr: 'Conditions d\'utilisation', en: 'Terms of service' },
        description: { fr: 'Les conditions d\'utilisation du site.', en: 'The terms of use of the site.' },
        addresses: { fr: ['/conditions'], en: ['/tos'] },
    },
    {
        name: 'contact',
        title: { fr: 'Nous joindre', en: 'Contact us' },
        description: {
            fr: `Les adresses courriel et l'adresse postale de ${company.name}, et comment signaler une vulnérabilité.`,
            en: `The email and mailing addresses of ${company.name}, and how to report a vulnerability.`,
        },
        addresses: { fr: ['/nous-joindre'], en: ['/contact', '/contact-us'] },
    },
];

/** A page by its name. For the downloads, the one that opens the category, or none. */
export function pageNamed(name: PageName, category?: string): Page {
    const page = pages.find(page => page.name === name && page.category === category);
    if (!page) throw new Error(`No page is named ${[name, category].filter(Boolean).join('/')}.`);
    return page;
}

/** The main address of a page, for a link of the site. */
export const addressOf = (page: Page, language: Language) => page.addresses[language][0];

/** The same with the site's name, for search engines and shared links. */
export const urlOf = (page: Page, language: Language) => site + addressOf(page, language);

/** The file a web server gives for an address: /about is about.html. */
export const fileOf = (address: string) => (address === '/' ? 'index.html' : `${address.slice(1)}.html`);
