import type { ReactNode } from 'react';
import { Icon } from './Icon.tsx';

/** The frame of a page: its icon and main title, then its text. */
export const Card = ({ icon, title, children }: { icon: string; title: string; children: ReactNode }) => (
    <section className="card page-card mb-3">
        <div className="card-header pt-3">
            <h1 className="card-title h4"><Icon svg={icon} /> {title}</h1>
        </div>
        <div className="card-body">{children}</div>
    </section>
);
