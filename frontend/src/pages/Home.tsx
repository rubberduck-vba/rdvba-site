import type { ReactNode } from 'react';
import { type Language, type Page, pageNamed, type Text } from '../../pages.ts';
import download from '../icons/download.svg?raw';
import github from '../icons/github.svg?raw';
import digging from '../icons/person-digging.svg?raw';
import readme from '../icons/readme.svg?raw';
import wordpress from '../icons/wordpress-simple.svg?raw';
import { Fold } from '../parts/Fold.tsx';
import { Html } from '../parts/Html.tsx';
import { Icon } from '../parts/Icon.tsx';
import { Picture } from '../parts/Picture.tsx';
import { Themed } from '../parts/Themed.tsx';
import featuresEn from '../texts/features.en.html?raw';
import featuresFr from '../texts/features.fr.html?raw';
import { home } from '../texts/home.ts';
import legacyFeaturesEn from '../texts/legacy-features.en.html?raw';
import legacyFeaturesFr from '../texts/legacy-features.fr.html?raw';

const features: Text = { fr: featuresFr, en: featuresEn };
const legacyFeatures: Text = { fr: legacyFeaturesFr, en: legacyFeaturesEn };

const documentation = 'https://rubberduck-vba.github.io/RDCore';
const gettingStarted: Text = { fr: `${documentation}/getting-started.fr.html`, en: `${documentation}/getting-started.html` };
const documentationHome: Text = { fr: `${documentation}/index.fr.html`, en: `${documentation}/index.html` };

const Links = ({ children }: { children: ReactNode }) => <ul className="list-unstyled link-row mb-0">{children}</ul>;

const IconLink = ({ icon, href, children }: { icon: string; href: string; children: ReactNode }) => (
    <li><Icon svg={icon} /> <a href={href}>{children}</a></li>
);

export function Home({ language }: { page: Page; language: Language }) {
    const { platform, rubberduck } = home;
    const downloads = pageNamed('downloads');
    const roadmap = pageNamed('roadmap');
    const legacyDownloads = `${downloads.addresses[language][0]}/rubberduck-v2-x`;
    return (
        <>
            <section className="text-center py-3">
                <h1>{home.title[language]}</h1>
                <Picture
                    name="vivat-cucumis-stonecore" widths={[432, 863]} height={126} alt={home.stone[language]}
                    className="hero my-3" shownAt="(min-width: 900px) 863px, 100vw"
                />
                <p className="lead measure mx-auto">{home.lead[language]}</p>
                <p>
                    <a className="btn btn-primary m-1" href={gettingStarted[language]}>{home.start[language]}</a>
                    <a className="btn btn-outline-secondary m-1" href={downloads.addresses[language][0]}>{downloads.title[language]}</a>
                </p>
            </section>
            <section className="card page-card home-card mb-4">
                <div className="card-body">
                    <h2>{platform.title[language]}</h2>
                    <p>{platform.editors[language]}</p>
                    <p>{platform.prompt[language]}</p>
                    <p>{platform.alpha[language]}</p>
                    <Fold label={home.features[language]}><Html html={features[language]} /></Fold>
                    <Links>
                        <IconLink icon={readme} href={documentationHome[language]}>{platform.documentation[language]}</IconLink>
                        <IconLink icon={readme} href="https://rubberduck-vba.github.io/RDCore.SDK/">{platform.sdk[language]}</IconLink>
                        <IconLink icon={digging} href={roadmap.addresses[language][0]}>{roadmap.title[language]}</IconLink>
                        <IconLink icon={github} href="https://github.com/rubberduck-vba/RDCore">{platform.source[language]}</IconLink>
                    </Links>
                </div>
            </section>
            <section className="card page-card home-card mb-4">
                <div className="card-body">
                    <h2>{rubberduck.title[language]}</h2>
                    <div className="text-center my-3">
                        <Themed
                            light={<Picture name="rubberduck-title" widths={[400, 800]} height={65} alt="" lazy />}
                            dark={<Picture name="rubberduck-title-light" widths={[400, 800]} height={65} alt="" lazy />}
                        />
                    </div>
                    <div className="d-sm-flex align-items-center gap-4">
                        <p className="flex-fill">{rubberduck.summary[language]}</p>
                        <div className="text-center flex-shrink-0">
                            <Picture name="legacy-ducky" widths={[160, 320]} height={143} alt={rubberduck.logo[language]} lazy />
                        </div>
                    </div>
                    <Fold label={home.features[language]}><Html html={legacyFeatures[language]} /></Fold>
                    <Links>
                        <IconLink icon={download} href={legacyDownloads}>{downloads.title[language]}</IconLink>
                        <IconLink icon={github} href="https://github.com/rubberduck-vba/Rubberduck">{rubberduck.source[language]}</IconLink>
                        <IconLink icon={wordpress} href="https://rubberduckvba.blog">{rubberduck.blog[language]}</IconLink>
                    </Links>
                </div>
            </section>
        </>
    );
}
