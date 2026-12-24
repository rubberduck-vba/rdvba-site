import type { Text } from '../pages.ts';

export const siteName = 'rubberduckvba.ca';
export const site = `https://${siteName}`;

const legalName = '9562-7303 Québec inc.';

/**
 * What the pages tell search engines about the company: its name, its site and its logo, and nothing else.
 */
export const company = {
    '@context': 'https://schema.org',
    '@type': 'Organization',
    name: legalName,
    url: `${site}/`,
    logo: `${site}/images/vector-ducky.svg`,
} as const;

const inBoth = (text: string): Text => ({ fr: text, en: text });

/** How to reach the company, for the contact page. */
export const contactDetails: {
    readonly emails: readonly { readonly label: Text; readonly address: Text }[];
    readonly mail: readonly string[];
} = {
    emails: [
        {
            label: inBoth('Administration'),
            address: inBoth(`admin@${siteName}`),
        },
        {
            label: { fr: 'Soutien technique', en: 'Technical support' },
            address: inBoth(`support@${siteName}`),
        },
        {
            label: { fr: 'Confidentialité', en: 'Privacy' },
            address: { fr: `confidentialite@${siteName}`, en: `privacy@${siteName}` },
        },
    ],
    mail: [legalName, '275-1055 RUE LUCIEN-L\'ALLIER', 'MONTREAL, QC H3G 3C4'],
};
