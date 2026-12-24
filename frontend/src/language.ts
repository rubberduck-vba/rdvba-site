import { createContext, useContext } from 'react';
import type { Language, Text } from '../pages.ts';

/**
 * The language of the page, or of a part of it. `Document` gives it to a page when the build writes it, and `client.tsx`
 * to each part that runs in the browser.
 */
export const LanguageContext = createContext<Language | undefined>(undefined);

export function useLanguage(): Language {
    const language = useContext(LanguageContext);
    if (!language) throw new Error('No LanguageContext is around this component.');
    return language;
}

/** Gives a text of the site in the language of the page. */
export function useText(): (text: Text) => string {
    const language = useLanguage();
    return text => text[language];
}
