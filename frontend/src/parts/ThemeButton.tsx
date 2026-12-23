import moon from '@fortawesome/fontawesome-free/svgs/solid/moon.svg?raw';
import sun from '@fortawesome/fontawesome-free/svgs/solid/sun.svg?raw';
import type { Language } from '../../pages.ts';
import { Icon } from './Icon.tsx';

const texts = {
    theme: { fr: 'Thème : ', en: 'Theme: ' },
    light: { fr: 'Clair', en: 'Light' },
    dark: { fr: 'Foncé', en: 'Dark' },
};

function toggleTheme() {
    const root = document.documentElement;
    const theme = root.dataset.bsTheme === 'dark' ? 'light' : 'dark';
    root.dataset.bsTheme = theme;
    try {
        localStorage.setItem('theme', theme);
    } catch {
        // Storage is refused: the theme lasts as long as the page.
    }
}

/**
 * Both themes are in the HTML and the styles show the current one, so the button is right before any script runs.
 */
export function ThemeButton({ language }: { language: Language }) {
    return (
        <button type="button" className="nav-link nav-large needs-script" onClick={toggleTheme}>
            <span className="only-light"><Icon svg={sun} /></span>
            <span className="only-dark"><Icon svg={moon} /></span>
            <span>
                <span className="visually-hidden">{texts.theme[language]}</span>
                <span className="only-light">{texts.light[language]}</span>
                <span className="only-dark">{texts.dark[language]}</span>
            </span>
        </button>
    );
}
