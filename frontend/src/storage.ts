/** What the browser keeps from one page to the next. When storage is refused, nothing is kept and nothing fails. */
export function readStored(key: string): string | null {
    try {
        return localStorage.getItem(key);
    } catch {
        return null;
    }
}

export function store(key: string, value: string) {
    try {
        localStorage.setItem(key, value);
    } catch {
        // Refused: the choice lasts as long as the page.
    }
}
