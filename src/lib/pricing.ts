import { Service } from '../types';
import { Language } from '../context/LanguageContext';

const MAX_DISPLAY_DISCOUNT = 25;

export const getCurrencyLabel = (language: Language = 'en') => language === 'ar' ? '\u062f\u0631\u0647\u0645' : 'AED';

export const formatCurrency = (value: number | string, language: Language = 'en') => {
    const formatted = `${value}\u00a0${getCurrencyLabel(language)}`;
    // Isolate mixed Arabic/Latin currency text so an RTL parent cannot visually reorder it.
    return language === 'ar' ? `\u2066${formatted}\u2069` : formatted;
};

export const formatPriceWithUnit = (value: number | string, unit: string, language: Language = 'en') => {
    const formatted = language === 'ar'
        ? `\u0627\u0644\u0633\u0639\u0631: ${value}\u00a0${getCurrencyLabel(language)}${unit ? ` ${unit}` : ''}`
        : `${value}\u00a0${getCurrencyLabel(language)}${unit ? ` ${unit}` : ''}`;
    // Start Arabic price strings with Arabic text so the browser establishes the correct bidi order.
    return language === 'ar' ? `\u2067${formatted}\u2069` : formatted;
};

export const getPricePresentation = (service: Service) => {
    const sourceOriginalPrice = Number(service.originalPrice);
    const hasComparePrice = Number.isFinite(sourceOriginalPrice) && sourceOriginalPrice > service.price;

    if (!hasComparePrice) return { originalPrice: undefined, discount: 0 };

    // Keep the storefront offer credible even if an imported legacy value is too high.
    const maximumDisplayOriginal = Math.floor(service.price / (1 - MAX_DISPLAY_DISCOUNT / 100));
    const originalPrice = Math.max(service.price + 1, Math.min(sourceOriginalPrice, maximumDisplayOriginal));
    return {
        originalPrice,
        discount: Math.round(((originalPrice - service.price) / originalPrice) * 100),
    };
};

export const getPriceUnitLabel = (service: Service, language: Language = 'en') => {
    const unit = service.priceUnit?.trim().toLowerCase();
    const key = unit === 'per seat' && service.slug === 'sofa-cleaning' ? 'perSeat' :
        unit === 'per hour' ? 'perHour' : unit === 'per day' ? 'perDay' : unit === 'per carpet' ? 'perCarpet' :
            unit === 'per mattress' ? 'perMattress' : unit === 'per seat' ? 'perSeat' : unit === 'per curtain' ? 'perCurtain' :
                unit === 'starts from' ? 'startsFrom' : /package|offer|deal|value pack/i.test(`${service.slug || ''} ${service.category}`) ? 'perPackage' : 'perService';
    const labels: Partial<Record<Language, Record<string, string>>> = {
        en: { perHour: 'per hour', perDay: 'per day', perCarpet: 'per carpet', perMattress: 'per mattress', perSeat: service.slug === 'sofa-cleaning' ? 'per sofa seat' : 'per seat', perCurtain: 'per curtain', perPackage: 'per package', perService: 'per service', startsFrom: 'starts from' },
        fr: { perHour: 'par heure', perDay: 'par jour', perCarpet: 'par tapis', perMattress: 'par matelas', perSeat: service.slug === 'sofa-cleaning' ? 'par siège de canapé' : 'par siège', perCurtain: 'par rideau', perPackage: 'par forfait', perService: 'par service', startsFrom: 'à partir de' },
        hi: { perHour: 'प्रति घंटा', perDay: 'प्रति दिन', perCarpet: 'प्रति कालीन', perMattress: 'प्रति गद्दा', perSeat: service.slug === 'sofa-cleaning' ? 'प्रति सोफा सीट' : 'प्रति सीट', perCurtain: 'प्रति परदा', perPackage: 'प्रति पैकेज', perService: 'प्रति सेवा', startsFrom: 'से शुरू' },
    };
    if (language === 'ar') {
        const arabicLabels: Record<string, string> = {
            perHour: '\u0641\u064a \u0627\u0644\u0633\u0627\u0639\u0629', perDay: '\u0641\u064a \u0627\u0644\u064a\u0648\u0645', perCarpet: '\u0644\u0644\u0633\u062c\u0627\u062f\u0629', perMattress: '\u0644\u0644\u0645\u0631\u062a\u0628\u0629', perSeat: service.slug === 'sofa-cleaning' ? '\u0644\u0645\u0642\u0639\u062f \u0627\u0644\u0623\u0631\u064a\u0643\u0629' : '\u0644\u0644\u0645\u0642\u0639\u062f', perCurtain: '\u0644\u0644\u0633\u062a\u0627\u0631\u0629', perPackage: '\u0644\u0644\u0628\u0627\u0642\u0629', perService: '\u0644\u0644\u062e\u062f\u0645\u0629', startsFrom: '\u064a\u0628\u062f\u0623 \u0645\u0646'
        };
        return arabicLabels[key] || labels.en?.[key] || key;
    }
    return labels[language]?.[key] || labels.en?.[key] || key;
};
