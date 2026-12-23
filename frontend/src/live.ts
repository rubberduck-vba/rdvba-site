import type { ComponentType } from 'react';
import type { Language } from '../pages.ts';
import { ThemeButton } from './parts/ThemeButton.tsx';

/**
 * The parts that run in the browser. The rest of a page is HTML only, and its texts are in no script.
 * `useId` gives a part another id in the browser than in the file, so a part names its own ids.
 */
export const liveParts = {
    theme: ThemeButton,
} satisfies Record<string, ComponentType<{ language: Language }>>;

export type LivePart = keyof typeof liveParts;
