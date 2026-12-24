/** A text of src/texts/. The HTML is this repository's own, and reviewed: no other text goes through here. */
export const Html = ({ html }: { html: string }) => <div dangerouslySetInnerHTML={{ __html: html }} />;
