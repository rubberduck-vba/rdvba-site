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
