import type { ReactNode } from 'react';
import type { Text } from '../../pages.ts';
import { useText } from '../language.ts';
import { home } from '../texts/home.ts';
import type { HtmlName } from '../texts/html.ts';
import { Fold } from './Fold.tsx';
import { Html } from './Html.tsx';
import { Icon } from './Icon.tsx';

/** A link of a product's card, after its icon. */
export const ProductLink = ({ icon, children }: { icon: string; children: ReactNode }) =>
    <li><Icon svg={icon} /> {children}</li>;

interface ProductCardProps {
    title: Text;
    /** The text that unfolds. */
    features: HtmlName;
    /** Each one a `ProductLink`. */
    links: ReactNode;
    /** What the card says about the product. */
    children: ReactNode;
}

/** A product on the home page: what it is, its features, and where to go next. */
export function ProductCard({ title, features, links, children }: ProductCardProps) {
    const text = useText();
    return (
        <section className="card page-card home-card mb-4">
            <div className="card-body">
                <h2>{text(title)}</h2>
                {children}
                <Fold label={text(home.features)}><Html name={features} /></Fold>
                <ul className="list-unstyled link-row mb-0">{links}</ul>
            </div>
        </section>
    );
}
