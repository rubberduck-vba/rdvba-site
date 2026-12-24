import type { ReactNode } from 'react';
import type { Text } from '../../pages.ts';
import type { Answer } from '../api.ts';
import { useText } from '../language.ts';

interface LoadedListProps<T> {
    state: Answer<unknown>['state'];
    items?: readonly T[];
    /** What to say when there is no list to show. */
    texts: Readonly<Record<'loading' | 'empty' | 'failed', Text>>;
    children: (items: readonly T[]) => ReactNode;
}

/** A list that the backend gives, or a sentence that says why it isn't there. Only the sentence is read aloud by itself. */
export function LoadedList<T>({ state, items = [], texts, children }: LoadedListProps<T>) {
    const text = useText();
    const sentence = state === 'ready' ? items.length === 0 && texts.empty : texts[state];
    return (
        <div className="loaded-list needs-script">
            <div role="status">{sentence && <p>{text(sentence)}</p>}</div>
            {items.length > 0 && children(items)}
        </div>
    );
}
