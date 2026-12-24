// Invented answers of the site's backend, in the shapes that src/api.ts declares. The tests and the preview use them.
import type { BlogPosts, Download, DownloadCategory, SiteMessage } from '../src/api.ts';

const file = (name: string, version: string, more: Partial<Download> = {}): Download => ({
    title: 'Invented tool',
    titleFR: 'Outil inventé',
    descriptionEN: 'An invented file.',
    descriptionFR: 'Un fichier inventé.',
    version,
    avlbSinceDate: '2026-02-01T00:00:00Z',
    downloadAssetExternalUrl: `https://github.com/invented/tool/releases/download/v${version}/${name}`,
    downloadFileName: name,
    size: 12_345_678,
    sha256: '0123456789abcdef'.repeat(4),
    ...more,
});

export const categories: readonly DownloadCategory[] = [
    {
        key: 'rdcore', title: 'Invented platform', titleFR: 'Plateforme inventée',
        descriptionEN: 'An invented category.', descriptionFR: 'Une catégorie inventée.',
        downloadItems: [file('tool.zip', '2.0'), file('tool.zip', '1.0', { avlbSinceDate: null, sha256: 'fedcba9876543210'.repeat(4) })],
    },
    {
        key: 'archives', title: 'Invented archives', titleFR: 'Archives inventées',
        descriptionEN: '', descriptionFR: '',
        downloadItems: [file('an-invented-file-with-a-very-long-name-that-a-phone-has-to-wrap.zip', '0.1', { title: 'Old <b>tool</b>', descriptionEN: '' })],
    },
];

export const posts: BlogPosts = {
    items: [
        { title: 'An invented post, with <em>marks</em> & signs', url: 'https://rubberduckvba.blog/2026/02/01/invented/', postedAt: '2026-02-01T03:30:00Z' },
        { title: 'An older invented post', url: 'https://rubberduckvba.blog/2026/01/15/older/', postedAt: '2026-01-15T15:00:00Z' },
    ],
};

export const message: SiteMessage = {
    key: 'invented', messageEN: 'An invented message.', messageFR: 'Un message inventé.', kind: 'warning',
};

/** What tests/server.ts answers under /api. There is no message, as on most days. */
export const answers: Readonly<Record<string, unknown>> = {
    '/api/downloads/categories': categories,
    '/api/blog/latest': posts,
    '/api/admin/sitemessage': undefined,
};
