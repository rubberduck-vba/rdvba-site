import bullhorn from '@fortawesome/fontawesome-free/svgs/solid/bullhorn.svg?raw';
import cart from '@fortawesome/fontawesome-free/svgs/solid/cart-shopping.svg?raw';
import info from '@fortawesome/fontawesome-free/svgs/solid/circle-info.svg?raw';
import download from '@fortawesome/fontawesome-free/svgs/solid/download.svg?raw';
import house from '@fortawesome/fontawesome-free/svgs/solid/house.svg?raw';
import user from '@fortawesome/fontawesome-free/svgs/solid/user.svg?raw';
import { type Language, type PageName, pageNamed } from '../../pages.ts';
import { company } from '../company.ts';
import { Icon } from './Icon.tsx';
import { Live } from './Live.tsx';
import { Menu } from './Menu.tsx';

const texts = {
    navigation: { fr: 'Navigation principale', en: 'Main navigation' },
    unfold: { fr: 'Menu', en: 'Menu' },
    aboutMenu: { fr: 'À propos', en: 'About' },
};

const links: readonly { name: PageName; icon: string }[] = [
    { name: 'home', icon: house },
    { name: 'news', icon: bullhorn },
    { name: 'downloads', icon: download },
    { name: 'marketplace', icon: cart },
    { name: 'profile', icon: user },
];

const aboutLinks: readonly PageName[] = ['about', 'faq', 'roadmap', 'privacy', 'terms', 'contact'];

export interface HeaderProps {
    language: Language;
    /** The page being read; none on the page for an unknown address. */
    current?: PageName;
    /** This page's address in the other language. */
    otherAddress: string;
}

export function Header({ language, current, otherAddress }: HeaderProps) {
    const other: Language = language === 'fr' ? 'en' : 'fr';
    const linkTo = (name: PageName) => ({
        href: pageNamed(name).addresses[language][0],
        'aria-current': name === current ? 'page' as const : undefined,
    });

    return (
        <header>
            <nav className="navbar navbar-expand-lg border-bottom mx-2 px-3" aria-label={texts.navigation[language]}>
                <a className="navbar-brand" href={pageNamed('home').addresses[language][0]}>
                    <span className="logo-box" aria-hidden="true" />
                    <strong className="d-block fs-3 lh-sm opacity-75">rubberduckvba.ca</strong>
                    <small className="d-block fs-6 text-body-secondary">{company.name}</small>
                </a>
                <details className="nav-fold d-lg-none">
                    <summary className="navbar-toggler">
                        <span className="navbar-toggler-icon" aria-hidden="true" />
                        <span className="visually-hidden">{texts.unfold[language]}</span>
                    </summary>
                </details>
                <div className="navbar-collapse collapse justify-content-end">
                    <ul className="navbar-nav align-items-lg-center">
                        {links.map(({ name, icon }) => (
                            <li className="nav-item" key={name}>
                                <a className="nav-link nav-large" {...linkTo(name)}>
                                    <Icon svg={icon} />
                                    <span>{pageNamed(name).title[language]}</span>
                                </a>
                            </li>
                        ))}
                        <li className="nav-item">
                            <Menu
                                label={<><Icon svg={info} /><span className="dropdown-toggle">{texts.aboutMenu[language]}</span></>}
                                current={current !== undefined && aboutLinks.includes(current)}
                            >
                                {aboutLinks.map(name => (
                                    <li key={name}>
                                        <a className="dropdown-item" {...linkTo(name)}>{pageNamed(name).title[language]}</a>
                                    </li>
                                ))}
                            </Menu>
                        </li>
                        <li className="nav-item">
                            <Live part="theme" language={language} />
                            <a
                                className="btn btn-sm btn-outline-secondary language-link"
                                href={otherAddress} hrefLang={other} lang={other} data-language={other}
                            >
                                {other === 'fr' ? 'Français' : 'English'}
                            </a>
                        </li>
                    </ul>
                </div>
            </nav>
        </header>
    );
}
