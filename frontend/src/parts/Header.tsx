import { type Page, type PageName, pageNamed } from '../../pages.ts';
import { company, siteName } from '../company.ts';
import { useText } from '../language.ts';
import { pageIcons } from '../pages/icons.ts';
import { Icon } from './Icon.tsx';
import { LanguageLink } from './LanguageLink.tsx';
import { Live } from './Live.tsx';
import { ThemedLogo } from './Logo.tsx';
import { Menu } from './Menu.tsx';
import { PageLink } from './PageLink.tsx';

const texts = {
    navigation: { fr: 'Navigation principale', en: 'Main navigation' },
    unfold: { fr: 'Menu', en: 'Menu' },
};

const links: readonly PageName[] = ['home', 'news', 'downloads', 'marketplace', 'profile'];
const aboutLinks: readonly PageName[] = ['about', 'faq', 'roadmap', 'privacy', 'terms', 'contact'];

const Brand = () => (
    <PageLink to="home" className="navbar-brand">
        <ThemedLogo width={72} alt="" />
        <strong className="d-block fs-3 lh-sm opacity-75">{siteName}</strong>
        <small className="d-block fs-6 text-body-secondary">{company.name}</small>
    </PageLink>
);

/** What a menu entry shows for a page: its icon and its title. */
function PageLabel({ to, className }: { to: PageName; className?: string }) {
    const text = useText();
    return (
        <>
            <Icon svg={pageIcons[to]} />
            <span className={className}>{text(pageNamed(to).title)}</span>
        </>
    );
}

/** The header of a page; `page` is none for an unknown address. */
export function Header({ page }: { page?: Page }) {
    const text = useText();
    return (
        <header>
            <nav className="navbar navbar-expand-lg border-bottom mx-2 px-3" aria-label={text(texts.navigation)}>
                <Brand />
                <details className="nav-fold d-lg-none">
                    <summary className="navbar-toggler">
                        <span className="navbar-toggler-icon" aria-hidden="true" />
                        <span className="visually-hidden">{text(texts.unfold)}</span>
                    </summary>
                </details>
                <div className="navbar-collapse collapse justify-content-end">
                    <ul className="navbar-nav align-items-lg-center">
                        {links.map(name => (
                            <li className="nav-item" key={name}>
                                <PageLink to={name} current={name === page?.name} className="nav-link nav-large">
                                    <PageLabel to={name} />
                                </PageLink>
                            </li>
                        ))}
                        <li className="nav-item">
                            <Menu
                                label={<PageLabel to="about" className="dropdown-toggle" />}
                                current={aboutLinks.some(name => name === page?.name)}
                            >
                                {aboutLinks.map(name => (
                                    <li key={name}><PageLink to={name} current={name === page?.name} className="dropdown-item" /></li>
                                ))}
                            </Menu>
                        </li>
                        <li className="nav-item">
                            <Live part="theme" />
                            <LanguageLink page={page} />
                        </li>
                    </ul>
                </div>
            </nav>
        </header>
    );
}
