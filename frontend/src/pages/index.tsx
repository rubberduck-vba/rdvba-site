import bullhorn from '@fortawesome/fontawesome-free/svgs/solid/bullhorn.svg?raw';
import cart from '@fortawesome/fontawesome-free/svgs/solid/cart-shopping.svg?raw';
import info from '@fortawesome/fontawesome-free/svgs/solid/circle-info.svg?raw';
import download from '@fortawesome/fontawesome-free/svgs/solid/download.svg?raw';
import envelope from '@fortawesome/fontawesome-free/svgs/solid/envelope.svg?raw';
import house from '@fortawesome/fontawesome-free/svgs/solid/house.svg?raw';
import lock from '@fortawesome/fontawesome-free/svgs/solid/lock.svg?raw';
import digging from '@fortawesome/fontawesome-free/svgs/solid/person-digging.svg?raw';
import question from '@fortawesome/fontawesome-free/svgs/solid/question.svg?raw';
import scale from '@fortawesome/fontawesome-free/svgs/solid/scale-balanced.svg?raw';
import user from '@fortawesome/fontawesome-free/svgs/solid/user.svg?raw';
import type { ReactNode } from 'react';
import type { Language, Page, PageName, Text } from '../../pages.ts';
import { Card } from '../parts/Card.tsx';
import faqEn from '../texts/faq.en.html?raw';
import faqFr from '../texts/faq.fr.html?raw';

type PageComponent = (props: { page: Page; language: Language }) => ReactNode;

// The HTML is this repository's own, and reviewed: no other text goes through here.
const content = (icon: string, html: Text): PageComponent => ({ page, language }) => (
    <Card icon={icon} title={page.title[language]}>
        <div dangerouslySetInnerHTML={{ __html: html[language] }} />
    </Card>
);

const message = (icon: string, text: Text): PageComponent => ({ page, language }) => (
    <Card icon={icon} title={page.title[language]}><p className="mb-0">{text[language]}</p></Card>
);

const unwritten = (icon: string) =>
    message(icon, { fr: 'Cette page est en préparation.', en: 'This page is being prepared.' });

/** What each page shows. The type requires every page of the list. */
export const components: Readonly<Record<PageName, PageComponent>> = {
    home: unwritten(house),
    news: unwritten(bullhorn),
    downloads: unwritten(download),
    marketplace: message(cart, { fr: 'La boutique est en construction.', en: 'The shop is being built.' }),
    profile: unwritten(user),
    about: unwritten(info),
    faq: content(question, { fr: faqFr, en: faqEn }),
    roadmap: unwritten(digging),
    privacy: unwritten(lock),
    terms: unwritten(scale),
    contact: unwritten(envelope),
};
