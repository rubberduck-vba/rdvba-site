import type { Download } from '../api.ts';
import { formatDay, formatSize } from '../format.ts';
import { useLanguage, useText } from '../language.ts';
import { CopyButton } from './CopyButton.tsx';

const texts = {
    download: { fr: 'Télécharger', en: 'Download' },
    checksum: { fr: 'Somme de contrôle SHA-256 :', en: 'SHA-256 checksum:' },
};

/** One version of a file: what it is, its link, and what it takes to check it. */
export function DownloadItem({ item }: { item: Download }) {
    const language = useLanguage();
    const text = useText();
    const description = text({ fr: item.descriptionFR, en: item.descriptionEN });
    const file = item.downloadFileName;
    return (
        <li className="border-top py-3">
            <h3 className="h6 mt-0">
                {text({ fr: item.titleFR, en: item.title })}, version {item.version}
            </h3>
            {description && <p>{description}</p>}
            <p className="link-row align-items-center">
                <a className="btn btn-sm btn-primary text-break" href={item.downloadAssetExternalUrl}>{text(texts.download)} {file}</a>
                <span>{formatSize(item.size, language)}</span>
                {item.avlbSinceDate && (
                    <time dateTime={item.avlbSinceDate.slice(0, 10)}>{formatDay(item.avlbSinceDate, language, 'UTC')}</time>
                )}
            </p>
            <p className="mb-1 small">{text(texts.checksum)} <code className="text-break">{item.sha256}</code></p>
            <CopyButton
                value={item.sha256}
                label={{ fr: `la somme de contrôle de ${file}, ${item.version}`, en: `the checksum of ${file}, ${item.version}` }}
            />
        </li>
    );
}
