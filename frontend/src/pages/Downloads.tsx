import { useText } from '../language.ts';
import { Live } from '../parts/Live.tsx';

const intro = {
    fr: 'Les versions publiées de RDCore et de Rubberduck sont aussi sur GitHub :',
    en: 'The releases of RDCore and Rubberduck are also on GitHub:',
};

export function Downloads({ category }: { category?: string }) {
    const text = useText();
    return (
        <>
            <p>
                {text(intro)} <a href="https://github.com/rubberduck-vba/RDCore/releases">RDCore</a>,{' '}
                <a href="https://github.com/rubberduck-vba/Rubberduck/releases">Rubberduck</a>.
            </p>
            <Live part="downloads" category={category} />
        </>
    );
}
