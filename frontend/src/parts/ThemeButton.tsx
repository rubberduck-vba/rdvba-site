import moon from '../icons/moon.svg?raw';
import sun from '../icons/sun.svg?raw';
import { useText } from '../language.ts';
import { toggleTheme } from '../theme.ts';
import { Icon } from './Icon.tsx';
import { Themed } from './Themed.tsx';

const texts = {
    theme: { fr: 'Thème : ', en: 'Theme: ' },
    light: { fr: 'Clair', en: 'Light' },
    dark: { fr: 'Foncé', en: 'Dark' },
};

export function ThemeButton() {
    const text = useText();
    return (
        <button type="button" className="nav-link nav-large needs-script" onClick={toggleTheme}>
            <Themed light={<Icon svg={sun} />} dark={<Icon svg={moon} />} />
            <span>
                <span className="visually-hidden">{text(texts.theme)}</span>
                <Themed light={text(texts.light)} dark={text(texts.dark)} />
            </span>
        </button>
    );
}
