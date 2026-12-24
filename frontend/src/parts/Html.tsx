import { useLanguage } from '../language.ts';
import { type HtmlName, htmlOf } from '../texts/html.ts';

/** A text of src/texts/, by its name. The HTML is this repository's own, and reviewed: no other text goes through here. */
export const Html = ({ name }: { name: HtmlName }) =>
    <div dangerouslySetInnerHTML={{ __html: htmlOf(name, useLanguage()) }} />;
