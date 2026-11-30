/** Shared language state used by the UI and the Supabase transport layer. */
export const LANGUAGE_STORAGE_KEY = 'purity-language';
export const DEFAULT_LANGUAGE = 'en';

const LANGUAGE_CODE_PATTERN = /^[a-z]{2,3}(?:-[a-z]{2,4})?$/i;

export const normalizeLanguageCode = (value: string | null | undefined): string => {
    const candidate = value?.trim().toLowerCase();
    if (!candidate) return DEFAULT_LANGUAGE;

    // The API contract uses base codes (`ar`, `en`, `fr`). Normalize values
    // such as `en-US` so they match the translation rows consistently.
    const baseCode = candidate.split('-')[0];
    return /^[a-z]{2,3}$/.test(baseCode) ? baseCode : DEFAULT_LANGUAGE;
};

export const isLanguageCode = (value: string | null | undefined): boolean =>
    Boolean(value && LANGUAGE_CODE_PATTERN.test(value.trim()));

export const getCurrentLanguageCode = (): string => {
    if (typeof window === 'undefined') return DEFAULT_LANGUAGE;

    try {
        const savedLanguage = window.localStorage.getItem(LANGUAGE_STORAGE_KEY);
        if (isLanguageCode(savedLanguage)) return normalizeLanguageCode(savedLanguage);
    } catch {
        // Storage may be unavailable in private browsing or native webviews.
    }

    return normalizeLanguageCode(window.navigator.language);
};

export const saveLanguageCode = (language: string): void => {
    const normalized = normalizeLanguageCode(language);
    try {
        window.localStorage.setItem(LANGUAGE_STORAGE_KEY, normalized);
    } catch {
        // The in-memory selection remains active when storage is unavailable.
    }
};
