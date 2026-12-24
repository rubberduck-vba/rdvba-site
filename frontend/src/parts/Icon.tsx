/**
 * A Font Awesome drawing, from the text of its SVG file. It is decoration: the text beside it says what it means.
 */
export const Icon = ({ svg }: { svg: string }) =>
    <span className="icon" aria-hidden="true" dangerouslySetInnerHTML={{ __html: svg }} />;
