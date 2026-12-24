import { useText } from '../language.ts';
import { Live } from '../parts/Live.tsx';

const intro = { fr: 'Les nouvelles sont sur le blogue, en anglais :', en: 'The news is on the blog:' };

export function News() {
    const text = useText();
    return (
        <>
            <p>{text(intro)} <a href="https://rubberduckvba.blog">rubberduckvba.blog</a>.</p>
            <Live part="posts" />
        </>
    );
}
