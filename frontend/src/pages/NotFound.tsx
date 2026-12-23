import question from '@fortawesome/fontawesome-free/svgs/solid/question.svg?raw';
import { pageNamed } from '../../pages.ts';
import { Card } from '../parts/Card.tsx';

export const notFoundTitle = 'Page introuvable';

/** One file answers every unknown address, so it speaks both languages. */
export const NotFound = () => (
    <Card icon={question} title={notFoundTitle}>
        <p>Aucune page n'est à cette adresse. <a href={pageNamed('home').addresses.fr[0]}>Retour à l'accueil</a></p>
        <div lang="en">
            <h2 className="h5">Page not found</h2>
            <p className="mb-0">No page is at this address. <a href={pageNamed('home').addresses.en[0]}>Back to the home page</a></p>
        </div>
    </Card>
);
