import type { ReactNode } from 'react';
import down from '../icons/angle-down.svg?raw';
import { Icon } from './Icon.tsx';

/** A text that unfolds, without a script. */
export const Fold = ({ label, open, children }: { label: ReactNode; open?: boolean; children: ReactNode }) => (
    <details className="fold my-3" open={open}>
        <summary className="btn btn-outline-secondary">{label} <Icon svg={down} /></summary>
        <div className="pt-3">{children}</div>
    </details>
);
