import { contactDetails } from '../company.ts';
import { useText } from '../language.ts';
import { Html } from '../parts/Html.tsx';

const texts = {
    intro: {
        fr: 'Une question, un commentaire, une demande? Écrivez-nous, à l\'adresse qui convient le mieux.',
        en: 'A question, a comment, a request? Write to us, at the address that fits best.',
    },
    email: { fr: 'Courriel', en: 'Email' },
    mail: { fr: 'Adresse postale', en: 'Mailing address' },
};

export function Contact() {
    const text = useText();
    return (
        <>
            <p>{text(texts.intro)}</p>
            <h2>{text(texts.email)}</h2>
            <dl>
                {contactDetails.emails.map(({ label, address }) => (
                    <div className="mb-2" key={address.en}>
                        <dt>{text(label)}</dt>
                        <dd className="mb-0"><a href={`mailto:${text(address)}`}>{text(address)}</a></dd>
                    </div>
                ))}
            </dl>
            <h2>{text(texts.mail)}</h2>
            <address>
                {contactDetails.mail.map(line => <span className="d-block" key={line}>{line}</span>)}
            </address>
            <Html name="contact" />
        </>
    );
}
