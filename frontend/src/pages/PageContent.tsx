import type { ReactNode } from 'react';
import type { Page, PageName } from '../../pages.ts';
import { useText } from '../language.ts';
import { Card } from '../parts/Card.tsx';
import { Html } from '../parts/Html.tsx';
import { Picture } from '../parts/Picture.tsx';
import { Contact } from './Contact.tsx';
import { Downloads } from './Downloads.tsx';
import { Home } from './Home.tsx';
import { pageIcons } from './icons.ts';
import { News } from './News.tsx';

/** What each page shows in its card. The type requires every page of the list; the home page has cards of its own. */
const bodies: Readonly<Record<Exclude<PageName, 'home'>, (page: Page) => ReactNode>> = {
    news: () => <News />,
    downloads: ({ category }) => <Downloads category={category} />,
    about: () => <Html name="about" />,
    faq: () => (
        <>
            <Html name="faq" />
            <div className="text-center mt-4">
                <Picture name="stone-vivat-cucumis" widths={[352, 701]} height={368} alt="" lazy />
            </div>
        </>
    ),
    roadmap: () => <Html name="roadmap" />,
    privacy: () => <Html name="privacy" />,
    terms: () => <Html name="terms" />,
    contact: () => <Contact />,
};

export function PageContent({ page }: { page: Page }) {
    const { name, title } = page;
    const text = useText();
    if (name === 'home') return <Home />;
    return <Card icon={pageIcons[name]} title={text(title)}>{bodies[name](page)}</Card>;
}
