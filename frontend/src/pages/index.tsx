import bullhorn from '../icons/bullhorn.svg?raw';
import cart from '../icons/cart-shopping.svg?raw';
import info from '../icons/circle-info.svg?raw';
import download from '../icons/download.svg?raw';
import lock from '../icons/lock.svg?raw';
import digging from '../icons/person-digging.svg?raw';
import question from '../icons/question.svg?raw';
import scale from '../icons/scale-balanced.svg?raw';
import user from '../icons/user.svg?raw';
import type { ReactNode } from 'react';
import type { Language, Page, PageName, Text } from '../../pages.ts';
import { Card } from '../parts/Card.tsx';
import { Html } from '../parts/Html.tsx';
import { Picture } from '../parts/Picture.tsx';
import aboutEn from '../texts/about.en.html?raw';
import aboutFr from '../texts/about.fr.html?raw';
import faqEn from '../texts/faq.en.html?raw';
import faqFr from '../texts/faq.fr.html?raw';
import roadmapEn from '../texts/roadmap.en.html?raw';
import roadmapFr from '../texts/roadmap.fr.html?raw';
import { Contact } from './Contact.tsx';
import { Home } from './Home.tsx';

type PageComponent = (props: { page: Page; language: Language }) => ReactNode;

const content = (icon: string, html: Text, picture?: ReactNode): PageComponent => ({ page, language }) => (
    <Card icon={icon} title={page.title[language]}>
        <Html html={html[language]} />
        {picture && <div className="text-center mt-4">{picture}</div>}
    </Card>
);

const message = (icon: string, text: Text): PageComponent => ({ page, language }) => (
    <Card icon={icon} title={page.title[language]}><p className="mb-0">{text[language]}</p></Card>
);

const unwritten = (icon: string) =>
    message(icon, { fr: 'Cette page est en préparation.', en: 'This page is being prepared.' });

const revised = (icon: string) => message(icon, {
    fr: 'Ce texte est en révision. Il sera publié ici.',
    en: 'This text is being revised. It will be published here.',
});

const stone = <Picture name="stone-vivat-cucumis" widths={[352, 701]} height={368} alt="" lazy />;

/** What each page shows. The type requires every page of the list. */
export const components: Readonly<Record<PageName, PageComponent>> = {
    home: Home,
    news: unwritten(bullhorn),
    downloads: unwritten(download),
    marketplace: message(cart, { fr: 'La boutique est en construction.', en: 'The shop is being built.' }),
    profile: unwritten(user),
    about: content(info, { fr: aboutFr, en: aboutEn }),
    faq: content(question, { fr: faqFr, en: faqEn }, stone),
    roadmap: content(digging, { fr: roadmapFr, en: roadmapEn }),
    privacy: revised(lock),
    terms: revised(scale),
    contact: Contact,
};
