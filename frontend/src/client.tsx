import './styles/site.css';
import { hydrateRoot } from 'react-dom/client';
import { type LivePart, liveParts } from './live.ts';
import { closeMenus } from './menus.ts';

closeMenus();

const language = document.documentElement.lang === 'en' ? 'en' : 'fr';
for (const element of document.querySelectorAll<HTMLElement>('[data-live]')) {
    const Part = liveParts[element.dataset.live as LivePart];
    hydrateRoot(element, <Part language={language} />);
}
