import type { Text } from '../../pages.ts';
import github from '../icons/github.svg?raw';
import readme from '../icons/readme.svg?raw';
import wordpress from '../icons/wordpress-simple.svg?raw';
import { useText } from '../language.ts';
import { PageLink } from '../parts/PageLink.tsx';
import { Picture } from '../parts/Picture.tsx';
import { ProductCard, ProductLink } from '../parts/ProductCard.tsx';
import { Themed } from '../parts/Themed.tsx';
import { home } from '../texts/home.ts';
import { pageIcons } from './icons.ts';

const documentation = 'https://rubberduck-vba.github.io/RDCore';
const gettingStarted: Text = { fr: `${documentation}/getting-started.fr.html`, en: `${documentation}/getting-started.html` };
const documentationHome: Text = { fr: `${documentation}/index.fr.html`, en: `${documentation}/index.html` };

function Welcome() {
    const text = useText();
    return (
        <section className="text-center py-3">
            <h1>{text(home.title)}</h1>
            <Picture
                name="vivat-cucumis-stonecore" widths={[432, 863]} height={126} alt={text(home.stone)}
                className="hero my-3" shownAt="(min-width: 900px) 863px, 100vw"
            />
            <p className="lead measure mx-auto">{text(home.lead)}</p>
            <p>
                <a className="btn btn-primary m-1" href={text(gettingStarted)}>{text(home.start)}</a>
                <PageLink to="downloads" className="btn btn-outline-secondary m-1" />
            </p>
        </section>
    );
}

function Platform() {
    const text = useText();
    const { platform } = home;
    return (
        <ProductCard
            title={platform.title} features="features"
            links={
                <>
                    <ProductLink icon={readme}><a href={text(documentationHome)}>{text(platform.documentation)}</a></ProductLink>
                    <ProductLink icon={readme}><a href="https://rubberduck-vba.github.io/RDCore.SDK/">{text(platform.sdk)}</a></ProductLink>
                    <ProductLink icon={pageIcons.roadmap}><PageLink to="roadmap" /></ProductLink>
                    <ProductLink icon={github}><a href="https://github.com/rubberduck-vba/RDCore">{text(platform.source)}</a></ProductLink>
                </>
            }
        >
            <p>{text(platform.editors)}</p>
            <p>{text(platform.prompt)}</p>
            <p>{text(platform.alpha)}</p>
        </ProductCard>
    );
}

function Rubberduck() {
    const text = useText();
    const { rubberduck } = home;
    return (
        <ProductCard
            title={rubberduck.title} features="legacy-features"
            links={
                <>
                    <ProductLink icon={pageIcons.downloads}><PageLink to="downloads" category="rubberduck-v2-x" /></ProductLink>
                    <ProductLink icon={github}><a href="https://github.com/rubberduck-vba/Rubberduck">{text(rubberduck.source)}</a></ProductLink>
                    <ProductLink icon={wordpress}><a href="https://rubberduckvba.blog">{text(rubberduck.blog)}</a></ProductLink>
                </>
            }
        >
            <div className="text-center my-3">
                <Themed
                    light={<Picture name="rubberduck-title" widths={[400, 800]} height={65} alt="" lazy />}
                    dark={<Picture name="rubberduck-title-light" widths={[400, 800]} height={65} alt="" lazy />}
                />
            </div>
            <div className="d-sm-flex align-items-center gap-4">
                <p className="flex-fill">{text(rubberduck.summary)}</p>
                <div className="text-center flex-shrink-0">
                    <Picture name="legacy-ducky" widths={[160, 320]} height={143} alt={text(rubberduck.logo)} lazy />
                </div>
            </div>
        </ProductCard>
    );
}

export const Home = () => <><Welcome /><Platform /><Rubberduck /></>;
