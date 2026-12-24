import question from '../icons/question.svg?raw';
import { LanguageContext } from '../language.ts';
import { Card } from '../parts/Card.tsx';
import { PageLink } from '../parts/PageLink.tsx';

export const notFoundTitle = 'Page introuvable';

/** One file answers every unknown address, so it speaks both languages. */
export const NotFound = () => (
    <Card icon={question} title={notFoundTitle}>
        <p>Aucune page n'est à cette adresse. <PageLink to="home">Retour à l'accueil</PageLink></p>
        <LanguageContext value="en">
            <div lang="en">
                <h2 className="h5">Page not found</h2>
                <p className="mb-0">No page is at this address. <PageLink to="home">Back to the home page</PageLink></p>
            </div>
        </LanguageContext>
    </Card>
);
