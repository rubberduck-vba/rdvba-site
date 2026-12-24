import type { Text } from '../pages.ts';

export const site = 'https://rubberduckvba.ca';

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

/** How to reach the company, for the contact page. */
export const contactDetails: {
    readonly emails: readonly { readonly label: Text; readonly address: Text }[];
    readonly mail: readonly string[];
} = {
    emails: [
        {
            label: { fr: 'Administration', en: 'Administration' },
            address: { fr: 'admin@rubberduckvba.ca', en: 'admin@rubberduckvba.ca' },
        },
        {
            label: { fr: 'Soutien technique', en: 'Technical support' },
            address: { fr: 'support@rubberduckvba.ca', en: 'support@rubberduckvba.ca' },
        },
        {
            label: { fr: 'Confidentialité', en: 'Privacy' },
            address: { fr: 'confidentialite@rubberduckvba.ca', en: 'privacy@rubberduckvba.ca' },
        },
    ],
    mail: [legalName, '275-1055 RUE LUCIEN-L\'ALLIER', 'MONTREAL, QC H3G 3C4'],
};
