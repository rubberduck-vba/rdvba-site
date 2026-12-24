export interface Tag {
    name: string;
    attributes: ReadonlyMap<string, string>;
}

/** The opening tags of a page's HTML, with their attributes. Comments are left out. */
export function tagsOf(html: string): Tag[] {
    const tags = html.replace(/<!--[\s\S]*?-->/g, '').matchAll(/<([a-z][\w-]*)((?:"[^"]*"|'[^']*'|[^"'>])*)>/gi);
    return Array.from(tags, ([, name = '', text = '']) => {
        const attributes = text.matchAll(/([^\s"'=/]+)(?:\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"']+)))?/g);
        return {
            name: name.toLowerCase(),
            attributes: new Map(Array.from(attributes, ([, key = '', double, single, bare]) =>
                [key.toLowerCase(), (double ?? single ?? bare ?? '').replaceAll('&amp;', '&')])),
        };
    });
}

/** The pictures a tag can load: its `src`, and those of its `srcset`, or of a preload's `imagesrcset`. */
export function picturesOf(attributes: Tag['attributes']): string[] {
    const sets = [attributes.get('srcset'), attributes.get('imagesrcset')];
    return [attributes.get('src'), ...sets.flatMap(set => set?.split(',').map(entry => entry.trim().split(/\s+/)[0]))]
        .filter(address => address !== undefined);
}

const loads = new Set(['script', 'img', 'source', 'iframe', 'video', 'audio', 'embed']);
const harmlessLinks = new Set(['canonical', 'alternate']);
const elsewhere = /^\s*(?:https?:)?\/\//i;

/** What the site's security policy would block in a page. */
export function policyProblems(html: string): string[] {
    const problems: string[] = [];
    for (const { name, attributes } of tagsOf(html)) {
        if (name === 'script' && !attributes.has('src') && attributes.get('type') !== 'application/ld+json') problems.push('an inline script');
        if (name === 'style') problems.push('a <style> element');
        for (const [key, value] of attributes) {
            if (key === 'style') problems.push(`a style attribute on <${name}>`);
            if (key.startsWith('on')) problems.push(`${key} on <${name}>`);
            if (/^\s*javascript:/i.test(value)) problems.push(`a javascript: address on <${name}>`);
        }
        const loaded = loads.has(name) ? picturesOf(attributes)
            : name === 'link' && !harmlessLinks.has(attributes.get('rel') ?? '') ? [attributes.get('href'), ...picturesOf(attributes)]
            : [];
        for (const address of loaded) {
            if (address !== undefined && elsewhere.test(address)) problems.push(`<${name}> loads ${address}`);
        }
    }
    return problems;
}
