import type { ComponentType } from 'react';
import { DownloadList } from './parts/DownloadList.tsx';
import { MessageBanner } from './parts/MessageBanner.tsx';
import { PostList } from './parts/PostList.tsx';
import { ThemeButton } from './parts/ThemeButton.tsx';

export type LivePart = 'theme' | 'message' | 'downloads' | 'posts';

/** What a page can tell a live part. It is in the page's HTML, as `data-` attributes, where the script reads it. */
export interface LiveProps {
    /** The download category of the page. */
    category?: string;
}

/**
 * The parts that run in the browser. The script gives them the page's language, and `LiveProps`. The rest of a page is
 * HTML only, and its texts are in no script.
 * `useId` gives a part another id in the browser than in the file, so a part names its own ids.
 */
export const liveParts: Readonly<Record<LivePart, ComponentType<LiveProps>>> = {
    theme: ThemeButton,
    message: MessageBanner,
    downloads: DownloadList,
    posts: PostList,
};
