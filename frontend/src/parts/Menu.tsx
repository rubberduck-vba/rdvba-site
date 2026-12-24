import type { ReactNode } from 'react';

interface MenuProps {
    label: ReactNode;
    /** Whether the page being read is in the menu. */
    current: boolean;
    children: ReactNode;
}

/**
 * A menu that opens without a script. `src/menus.ts` closes it on Escape and on a click elsewhere.
 */
export const Menu = ({ label, current, children }: MenuProps) => (
    <details className="dropdown" data-menu>
        <summary className={`nav-link nav-large${current ? ' current' : ''}`}>{label}</summary>
        <ul className="dropdown-menu dropdown-menu-end show">{children}</ul>
    </details>
);
