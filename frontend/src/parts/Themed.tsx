import type { ReactNode } from 'react';

/**
 * One version for each theme. Both are in the page and the styles show one, so the right one shows before any script runs.
 */
export const Themed = ({ light, dark }: { light: ReactNode; dark: ReactNode }) => (
    <>
        <span className="only-light">{light}</span>
        <span className="only-dark">{dark}</span>
    </>
);
