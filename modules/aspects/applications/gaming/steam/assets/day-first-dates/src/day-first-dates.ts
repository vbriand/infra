// Steam formats dates in English, which ICU writes month-first, US style: as
// plain "en" in its own windows, and as English in the account's country
// ("en-FR") on the Store, which falls back to US English where ICU has no data
// for that country. Swap any English locale that formats like US English for
// British English, day first, wherever the realm formats a date; every other
// locale is left as asked.

export type Realm = { Date: DateConstructor; Intl: typeof Intl };

const dayFirst = "en-GB";

// Dates and times that tell US English apart from other English locales.
const sample = Date.UTC(2026, 11, 9, 16, 23);
const styles: Intl.DateTimeFormatOptions[] = [{}, { dateStyle: "medium" }, { timeStyle: "short" }];

export const patchDateFormatting = (realm: Realm): void => {
  const Original = realm.Intl.DateTimeFormat;
  const signature = (locale: string): string =>
    styles.map((style) => new Original(locale, { ...style, timeZone: "UTC" }).format(sample)).join("|");
  const usEnglish = signature("en");

  // Whether a locale is English that ICU writes like US English, by locale.
  const monthFirstEnglish = new Map<string, boolean>();
  const isMonthFirstEnglish = (locale: string): boolean => {
    let known = monthFirstEnglish.get(locale);
    if (known === undefined) {
      try {
        known = new Intl.Locale(locale).language === "en" && signature(locale) === usEnglish;
      } catch {
        known = false; // Not a valid locale: leave it for the formatter to reject.
      }
      monthFirstEnglish.set(locale, known);
    }
    return known;
  };

  const swapLocale = (locale: unknown): unknown =>
    typeof locale === "string" && isMonthFirstEnglish(locale) ? dayFirst : locale;

  // No locales, or an empty list, means the realm's default (the browser's
  // language).
  const realmDefault = new Original().resolvedOptions().locale;

  const withDayFirst = (locales: unknown): unknown =>
    locales === undefined || (Array.isArray(locales) && locales.length === 0)
      ? swapLocale(realmDefault)
      : Array.isArray(locales)
        ? locales.map(swapLocale)
        : swapLocale(locales);

  // Calls `fn` with its first argument, the locales, swapped.
  const swappingLocales = <F extends (...args: any[]) => unknown>(fn: F): F =>
    new Proxy(fn, {
      apply: (target, thisArg, [locales, ...rest]) =>
        Reflect.apply(target, thisArg, [withDayFirst(locales), ...rest]),
    });

  // `Intl.DateTimeFormat` is both called and constructed.
  realm.Intl.DateTimeFormat = new Proxy(swappingLocales(Original), {
    construct: (target, [locales, options], newTarget) =>
      Reflect.construct(target, [withDayFirst(locales), options], newTarget),
  });

  const date = realm.Date.prototype;
  date.toLocaleDateString = swappingLocales(date.toLocaleDateString);
  date.toLocaleTimeString = swappingLocales(date.toLocaleTimeString);
  date.toLocaleString = swappingLocales(date.toLocaleString);
};
