import type { ReactNode } from 'react';
import type { Page, PageName, Text } from '../../pages.ts';
import { useText } from '../language.ts';
import { Card } from '../parts/Card.tsx';
import { Html } from '../parts/Html.tsx';
import { Picture } from '../parts/Picture.tsx';
import { Contact } from './Contact.tsx';
import { Home } from './Home.tsx';
import { pageIcons } from './icons.ts';

const texts = {
    unwritten: { fr: 'Cette page est en préparation.', en: 'This page is being prepared.' },
    revised: { fr: 'Ce texte est en révision. Il sera publié ici.', en: 'This text is being revised. It will be published here.' },
    shop: { fr: 'La boutique est en construction.', en: 'The shop is being built.' },
};

/** All that a page says, for one that has no content yet. */
const Message = ({ text }: { text: Text }) => <p className="mb-0">{useText()(text)}</p>;

/** What each page shows in its card. The type requires every page of the list; the home page has cards of its own. */
const bodies: Readonly<Record<Exclude<PageName, 'home'>, ReactNode>> = {
    news: <Message text={texts.unwritten} />,
    downloads: <Message text={texts.unwritten} />,
    marketplace: <Message text={texts.shop} />,
    profile: <Message text={texts.unwritten} />,
    about: <Html name="about" />,
    faq: (
        <>
            <Html name="faq" />
            <div className="text-center mt-4">
                <Picture name="stone-vivat-cucumis" widths={[352, 701]} height={368} alt="" lazy />
            </div>
        </>
    ),
    roadmap: <Html name="roadmap" />,
    privacy: <Message text={texts.revised} />,
    terms: <Message text={texts.revised} />,
    contact: <Contact />,
};

export function PageContent({ page: { name, title } }: { page: Page }) {
    const text = useText();
    if (name === 'home') return <Home />;
    return <Card icon={pageIcons[name]} title={text(title)}>{bodies[name]}</Card>;
}
