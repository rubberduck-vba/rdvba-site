import type { Language } from '../pages.ts';

const localeOf = (language: Language) => `${language}-CA`;

const units = [['gigabyte', 1e9], ['megabyte', 1e6], ['kilobyte', 1e3]] as const;

/** A file's size as people read it: 12.3 MB, 12,3 Mo. */
export function formatSize(bytes: number, language: Language): string {
    const [unit, size] = units.find(([, size]) => bytes >= size) ?? units[2];
    return new Intl.NumberFormat(localeOf(language), { style: 'unit', unit, maximumFractionDigits: 1 }).format(bytes / size);
}

/** The day of a moment, where the reader is or in the given time zone. */
export const formatDay = (moment: string, language: Language, timeZone?: string) =>
    new Intl.DateTimeFormat(localeOf(language), { dateStyle: 'long', timeZone }).format(new Date(moment));
