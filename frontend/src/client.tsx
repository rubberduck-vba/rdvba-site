import './styles/site.css';
import { hydrateRoot } from 'react-dom/client';
import { LanguageContext } from './language.ts';
import { liveParts } from './live.ts';
import { listenForMenus } from './menus.ts';

listenForMenus();

const language = document.documentElement.lang === 'en' ? 'en' : 'fr';
for (const [name, Part] of Object.entries(liveParts)) {
    for (const element of document.querySelectorAll<HTMLElement>(`[data-live="${name}"]`)) {
        hydrateRoot(element, <LanguageContext value={language}><Part category={element.dataset.category} /></LanguageContext>);
    }
}
