import './styles/site.css';
import { hydrateRoot } from 'react-dom/client';
import { LanguageContext } from './language.ts';
import { liveParts } from './live.ts';
import { closeMenus } from './menus.ts';

closeMenus();

const language = document.documentElement.lang === 'en' ? 'en' : 'fr';
for (const [name, Part] of Object.entries(liveParts)) {
    for (const element of document.querySelectorAll(`[data-live="${name}"]`)) {
        hydrateRoot(element, <LanguageContext value={language}><Part /></LanguageContext>);
    }
}
