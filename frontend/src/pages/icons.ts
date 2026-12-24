import type { PageName } from '../../pages.ts';
import bullhorn from '../icons/bullhorn.svg?raw';
import cart from '../icons/cart-shopping.svg?raw';
import info from '../icons/circle-info.svg?raw';
import download from '../icons/download.svg?raw';
import envelope from '../icons/envelope.svg?raw';
import house from '../icons/house.svg?raw';
import lock from '../icons/lock.svg?raw';
import digging from '../icons/person-digging.svg?raw';
import question from '../icons/question.svg?raw';
import scale from '../icons/scale-balanced.svg?raw';
import user from '../icons/user.svg?raw';

/** The icon of each page, wherever it shows. It isn't in pages.ts, because the tests read that file without Vite. */
export const pageIcons: Readonly<Record<PageName, string>> = {
    home: house,
    news: bullhorn,
    downloads: download,
    marketplace: cart,
    profile: user,
    about: info,
    faq: question,
    roadmap: digging,
    privacy: lock,
    terms: scale,
    contact: envelope,
};
