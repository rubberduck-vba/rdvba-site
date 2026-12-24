import type { Language, Page, Text } from '../../pages.ts';
import { contactDetails } from '../company.ts';
import envelope from '../icons/envelope.svg?raw';
import { Card } from '../parts/Card.tsx';
import { Html } from '../parts/Html.tsx';
import contactEn from '../texts/contact.en.html?raw';
import contactFr from '../texts/contact.fr.html?raw';

const texts = {
    intro: {
        fr: 'Une question, un commentaire, une demande? Écrivez-nous, à l\'adresse qui convient le mieux.',
        en: 'A question, a comment, a request? Write to us, at the address that fits best.',
    },
    email: { fr: 'Courriel', en: 'Email' },
    mail: { fr: 'Adresse postale', en: 'Mailing address' },
};

const more: Text = { fr: contactFr, en: contactEn };

export const Contact = ({ page, language }: { page: Page; language: Language }) => (
    <Card icon={envelope} title={page.title[language]}>
        <p>{texts.intro[language]}</p>
        <h2>{texts.email[language]}</h2>
        <dl>
            {contactDetails.emails.map(({ label, address }) => (
                <div className="mb-2" key={label.en}>
                    <dt>{label[language]}</dt>
                    <dd className="mb-0"><a href={`mailto:${address[language]}`}>{address[language]}</a></dd>
                </div>
            ))}
        </dl>
        <h2>{texts.mail[language]}</h2>
        <address>
            {contactDetails.mail.map(line => <span className="d-block" key={line}>{line}</span>)}
        </address>
        <Html html={more[language]} />
    </Card>
);
