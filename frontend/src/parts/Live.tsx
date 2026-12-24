import { type LivePart, type LiveProps, liveParts } from '../live.ts';

/** Marks a part for the browser's script to take over. */
export function Live({ part, category }: LiveProps & { part: LivePart }) {
    const Part = liveParts[part];
    return <div data-live={part} data-category={category}><Part category={category} /></div>;
}
