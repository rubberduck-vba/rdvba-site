export type Theme = 'light' | 'dark';

export const defaultTheme: Theme = 'light';

/**
 * Changes the theme, and keeps it for the next page.
 *
 * The page's `data-bs-theme` attribute is the theme, and the styles do the rest. No component holds a copy, because none
 * draws anything different: `Themed` puts both versions in the page. `public/head.js` sets the attribute before the page
 * is drawn. It can't import this file, so a test checks that it reads what is written here.
 */
export function toggleTheme() {
    const root = document.documentElement;
    const theme: Theme = root.dataset.bsTheme === 'dark' ? 'light' : 'dark';
    root.dataset.bsTheme = theme;
    try {
        localStorage.setItem('theme', theme);
    } catch {
        // Storage is refused: the theme lasts as long as the page.
    }
}
