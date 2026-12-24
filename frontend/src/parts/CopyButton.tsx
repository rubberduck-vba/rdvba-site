import { useState } from 'react';
import type { Text } from '../../pages.ts';
import check from '../icons/circle-check.svg?raw';
import copy from '../icons/copy.svg?raw';
import { useText } from '../language.ts';
import { Icon } from './Icon.tsx';

const texts = {
    copy: { fr: 'Copier', en: 'Copy' },
    copied: { fr: 'Copié', en: 'Copied' },
    refused: { fr: 'Le navigateur a refusé la copie. Sélectionnez le texte pour le copier.', en: 'The browser refused to copy. Select the text to copy it.' },
};

interface CopyButtonProps {
    value: string;
    /** What is copied, for those who don't see what is beside the button. */
    label: Text;
}

/** Copies a text, and says so until the reader goes elsewhere. */
export function CopyButton({ value, label }: CopyButtonProps) {
    const text = useText();
    const [result, setResult] = useState<'copied' | 'refused'>();

    const copyValue = async () => {
        try {
            await navigator.clipboard.writeText(value);
            setResult('copied');
        } catch {
            setResult('refused');
        }
    };

    return (
        <>
            <button
                type="button" className="btn btn-sm btn-outline-secondary"
                onClick={copyValue} onBlur={() => setResult(undefined)}
            >
                <Icon svg={result === 'copied' ? check : copy} /> {text(texts.copy)}
                <span className="visually-hidden"> {text(label)}</span>
            </button>
            <span role="status" className="ms-2 small">{result && text(texts[result])}</span>
        </>
    );
}
