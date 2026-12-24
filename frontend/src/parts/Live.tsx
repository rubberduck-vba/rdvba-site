import type { Language } from '../../pages.ts';
import { type LivePart, liveParts } from '../live.ts';

/** Marks a part for the browser's script to take over. */
export function Live({ part, language }: { part: LivePart; language: Language }) {
    const Part = liveParts[part];
    return <div data-live={part}><Part language={language} /></div>;
}
