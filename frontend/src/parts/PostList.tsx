import { type BlogPosts, useApi } from '../api.ts';
import { formatDay } from '../format.ts';
import { useLanguage } from '../language.ts';
import { LoadedList } from './LoadedList.tsx';

const texts = {
    loading: { fr: 'Chargement des articles…', en: 'Loading the posts…' },
    empty: { fr: 'Il n\'y a aucun article ici pour le moment. Ils sont tous sur le blogue.', en: 'There are no posts here at the moment. They are all on the blog.' },
    failed: {
        fr: 'La liste des articles n\'est pas disponible. Réessayez plus tard, ou allez sur le blogue.',
        en: 'The list of posts isn\'t available. Try again later, or go to the blog.',
    },
};

/** The blog's recent posts. The blog is in English. */
export function PostList() {
    const language = useLanguage();
    const { state, value } = useApi<BlogPosts>('blog/latest');
    return (
        <LoadedList state={state} items={value?.items} texts={texts}>
            {posts => (
                <ul className="list-unstyled mb-0">
                    {posts.map(({ url, title, postedAt }) => (
                        <li className="border-top py-3" key={url}>
                            <a className="fw-medium" href={url} hrefLang="en" lang="en">{title}</a>
                            <time className="d-block small text-body-secondary" dateTime={postedAt}>{formatDay(postedAt, language)}</time>
                        </li>
                    ))}
                </ul>
            )}
        </LoadedList>
    );
}
