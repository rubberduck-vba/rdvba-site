import { type DownloadCategory, useApi } from '../api.ts';
import { useText } from '../language.ts';
import { DownloadItem } from './DownloadItem.tsx';
import { Fold } from './Fold.tsx';
import { LoadedList } from './LoadedList.tsx';

const texts = {
    loading: { fr: 'Chargement des téléchargements…', en: 'Loading the downloads…' },
    empty: { fr: 'Il n\'y a aucun téléchargement ici pour le moment.', en: 'There are no downloads here at the moment.' },
    failed: {
        fr: 'La liste des téléchargements n\'est pas disponible. Réessayez plus tard, ou allez sur GitHub.',
        en: 'The list of downloads isn\'t available. Try again later, or go to GitHub.',
    },
};

function Category({ category, open }: { category: DownloadCategory; open: boolean }) {
    const text = useText();
    const description = text({ fr: category.descriptionFR, en: category.descriptionEN });
    return (
        <Fold label={<h2 className="d-inline h6 m-0">{text({ fr: category.titleFR, en: category.title })}</h2>} open={open}>
            {description && <p>{description}</p>}
            <ul className="list-unstyled mb-0">
                {category.downloadItems.map(item => <DownloadItem key={`${item.downloadFileName} ${item.version}`} item={item} />)}
            </ul>
        </Fold>
    );
}

/** The files of the site, by category. The page's own category is open; all are when the page has none, or has one without files. */
export function DownloadList({ category }: { category?: string }) {
    const { state, value } = useApi<readonly DownloadCategory[]>('downloads/categories');
    return (
        <LoadedList state={state} items={value} texts={texts}>
            {categories => {
                const known = categories.some(({ key }) => key === category);
                return categories.map(each => <Category key={each.key} category={each} open={!known || each.key === category} />);
            }}
        </LoadedList>
    );
}
