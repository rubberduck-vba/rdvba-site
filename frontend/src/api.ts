import { useEffect, useState } from 'react';

/** A file of the downloads page: one version of it. `GET /api/downloads/categories` answers the categories. */
export interface Download {
    readonly title: string;
    readonly titleFR: string;
    readonly descriptionEN: string;
    readonly descriptionFR: string;
    readonly version: string;
    /** The day of the release, at midnight UTC; none when nobody knows it. */
    readonly avlbSinceDate: string | null;
    readonly downloadAssetExternalUrl: string;
    readonly downloadFileName: string;
    /** In bytes. */
    readonly size: number;
    readonly sha256: string;
}

export interface DownloadCategory {
    /** The end of the category's address: `/downloads/<key>`. */
    readonly key: string;
    readonly title: string;
    readonly titleFR: string;
    readonly descriptionEN: string;
    readonly descriptionFR: string;
    readonly downloadItems: readonly Download[];
}

/** `GET /api/blog/latest`: the recent posts of the blog, newest first. */
export interface BlogPosts {
    readonly items: readonly { readonly title: string; readonly url: string; readonly postedAt: string }[];
}

/** `GET /api/admin/sitemessage`: the message that shows at this moment. The answer is a 204 when there is none. */
export interface SiteMessage {
    readonly key: string;
    readonly messageEN: string;
    readonly messageFR: string;
    readonly kind: 'info' | 'success' | 'warning' | 'danger';
}

export interface Answer<T> {
    readonly state: 'loading' | 'ready' | 'failed';
    /** Once it is ready. None for an answer without content. */
    readonly value?: T;
}

const patience = 15_000;

async function get<T>(path: string, signal: AbortSignal): Promise<T | undefined> {
    const response = await fetch(`/api/${path}`, { signal });
    if (!response.ok) throw new Error(`/api/${path} answered ${response.status}.`);
    return response.status === 204 ? undefined : await response.json() as T;
}

/** Asks the site's backend, once the page is open. An error, an answer that isn't JSON and no answer in time are all `failed`. */
export function useApi<T>(path: string): Answer<T> {
    const [answer, setAnswer] = useState<Answer<T>>({ state: 'loading' });
    useEffect(() => {
        const left = new AbortController();
        get<T>(path, AbortSignal.any([left.signal, AbortSignal.timeout(patience)])).then(
            value => setAnswer({ state: 'ready', value }),
            () => { if (!left.signal.aborted) setAnswer({ state: 'failed' }); },
        );
        return () => left.abort();
    }, [path]);
    return answer;
}
