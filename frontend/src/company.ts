export const site = 'https://rubberduckvba.ca';

/**
 * What the pages tell search engines about the company. The repository is public:
 * no address, no email and no person's name goes here.
 */
export const company = {
    '@context': 'https://schema.org',
    '@type': 'Organization',
    name: '9562-7303 Québec inc.',
    url: `${site}/`,
} as const;
