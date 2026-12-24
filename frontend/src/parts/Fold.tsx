import type { ReactNode } from 'react';
import down from '../icons/angle-down.svg?raw';
import { Icon } from './Icon.tsx';

/** A text that unfolds, without a script. */
export const Fold = ({ label, children }: { label: string; children: ReactNode }) => (
    <details className="fold my-3">
        <summary className="btn btn-outline-secondary">{label} <Icon svg={down} /></summary>
        <div className="pt-3">{children}</div>
    </details>
);
