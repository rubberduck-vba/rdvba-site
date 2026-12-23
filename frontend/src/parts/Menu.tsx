import type { ReactNode } from 'react';

/**
 * A menu that opens without a script. `src/menus.ts` closes it on Escape and on a click elsewhere.
 */
export const Menu = ({ label, children }: { label: ReactNode; children: ReactNode }) => (
    <details className="dropdown" data-menu>
        <summary className="nav-link nav-large">{label}</summary>
        <ul className="dropdown-menu dropdown-menu-end show">{children}</ul>
    </details>
);
