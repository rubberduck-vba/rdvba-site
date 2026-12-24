import { type Language, type PageName, pageNamed } from '../../pages.ts';
import { company } from '../company.ts';
import { Logo } from './Logo.tsx';

const links: readonly PageName[] = ['privacy', 'terms', 'contact'];

/** The legal notices are in both languages on every page. */
export const Footer = ({ language }: { language: Language }) => (
    <footer className="border-top pt-2 text-center">
        <hr />
        <p className="fw-medium my-2" lang="la">V I V A T ❤️ C U C U M I S ™</p>
        <hr />
        <div className="mb-4"><Logo width={200} alt={`Logo™ ${company.name}`} /></div>
        <div className="legal px-3">
            <p>© Copyright <strong>{company.name}</strong> (2026)</p>
            <p lang="fr">
                <em>
                    Seul, « Rubberduck » est utilisé pour fins de référence au projet open-source legacy{' '}
                    <strong>utilisé publiquement ainsi depuis 2015</strong> et sans lien ni affiliation avec tout tiers
                    détenteur d'une marque semblable dans quelque juridiction que ce soit.
                </em>
                <br />
                « Rubberduck VBA », « RDCore » et « VIVAT CUCUMIS » sont des marques de commerce revendiquées
                par {company.name} (en attente). Toutes les marques appartiennent à leur détenteur respectif.
                <br />
                RDCore n'est pas un produit de Microsoft et n'est pas affilié à Microsoft, ni directement, ni indirectement.
            </p>
            <p lang="en">
                <em>
                    If used alone, "Rubberduck" is used as a reference to the legacy open-source project{' '}
                    <strong>the same way it has been used publicly since 2015</strong> and without any links or affiliation
                    with any third-party trademark holders of a similar trademark in any jurisdiction.
                </em>
                <br />
                "Rubberduck VBA", "RDCore" and "VIVAT CUCUMIS" are trademarks claimed by {company.name} (pending).
                All trademarks belong to their respective owners.
                <br />
                RDCore is not a Microsoft product and is not affiliated with Microsoft, directly or indirectly.
            </p>
            <ul className="list-inline">
                {links.map(name => (
                    <li className="list-inline-item" key={name}>
                        <a href={pageNamed(name).addresses[language][0]}>{pageNamed(name).title[language]}</a>
                    </li>
                ))}
            </ul>
        </div>
    </footer>
);
