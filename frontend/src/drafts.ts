/** The first line of a text that isn't approved yet. It stays in the built page, where a deployment can look for it too. */
const mark = '<!-- draft -->';

/** The files that have a draft, among built pages or the texts of src/texts/. */
export const draftsIn = (files: ReadonlyMap<string, string>): string[] =>
    [...files].filter(([, html]) => html.includes(mark)).map(([name]) => name);
