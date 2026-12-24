import type { ComponentType } from 'react';
import { ThemeButton } from './parts/ThemeButton.tsx';

/**
 * The parts that run in the browser. The script gives them the page's language, and no props. The rest of a page is HTML
 * only, and its texts are in no script.
 * `useId` gives a part another id in the browser than in the file, so a part names its own ids.
 */
export const liveParts = {
    theme: ThemeButton,
} satisfies Record<string, ComponentType>;

export type LivePart = keyof typeof liveParts;
