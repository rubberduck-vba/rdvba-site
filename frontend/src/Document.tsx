import type { Language, Page } from '../pages.ts';
import { type Assets, Head } from './Head.tsx';
import { LanguageContext } from './language.ts';
import { NotFound } from './pages/NotFound.tsx';
import { PageContent } from './pages/PageContent.tsx';
import { Footer } from './parts/Footer.tsx';
import { Header } from './parts/Header.tsx';
import { Live } from './parts/Live.tsx';
import { defaultTheme } from './theme.ts';

const texts = { skip: { fr: 'Aller au contenu', en: 'Skip to the content' } };

const SideStrip = () => <div className="side-strip d-none d-md-block" />;

export interface DocumentProps {
    language: Language;
    /** The page; none for an unknown address. */
    page?: Page;
    assets: Assets;
}

export const Document = ({ language, page, assets }: DocumentProps) => (
    <LanguageContext value={language}>
        <html lang={language} data-bs-theme={defaultTheme}>
            <Head page={page} assets={assets} />
            <body>
                <a className="skip-link visually-hidden-focusable" href="#content">{texts.skip[language]}</a>
                <Header page={page} />
                <Live part="message" />
                <div className="d-flex">
                    <SideStrip />
                    <main id="content" tabIndex={-1} className="col-12 col-md-10 my-2 px-2">
                        {page ? <PageContent page={page} /> : <NotFound />}
                    </main>
                    <SideStrip />
                </div>
                <Footer />
            </body>
        </html>
    </LanguageContext>
);
