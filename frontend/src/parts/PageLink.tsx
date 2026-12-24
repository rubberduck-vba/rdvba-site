import type { ReactNode } from 'react';
import { addressOf, type PageName, pageNamed } from '../../pages.ts';
import { useLanguage } from '../language.ts';

interface PageLinkProps {
    to: PageName;
    /** The download category to open. */
    category?: string;
    /** Whether it is the page being read. */
    current?: boolean;
    className?: string;
    /** The page's title, when there is none. */
    children?: ReactNode;
}

/** A link to a page of the site, in the language of the page. */
export function PageLink({ to, category, current, className, children }: PageLinkProps) {
    const language = useLanguage();
    const page = pageNamed(to, category);
    return (
        <a className={className} href={addressOf(page, language)} aria-current={current ? 'page' : undefined}>
            {children ?? page.title[language]}
        </a>
    );
}
