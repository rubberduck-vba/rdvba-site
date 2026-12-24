import { type LivePart, liveParts } from '../live.ts';

/** Marks a part for the browser's script to take over. */
export function Live({ part }: { part: LivePart }) {
    const Part = liveParts[part];
    return <div data-live={part}><Part /></div>;
}
