// Steam formats dates in plain English ("en"), which ICU writes month-first,
// US style. Swap that locale for British English, day first, wherever the
// realm formats a date; every other locale is left as asked.

export type Realm = { Date: DateConstructor; Intl: typeof Intl };

const dayFirst = "en-GB";

// The English locales ICU writes month-first.
const monthFirstEnglish = new Set(["en", "en-us"]);

const swapLocale = (locale: unknown): unknown =>
  typeof locale === "string" && monthFirstEnglish.has(locale.toLowerCase()) ? dayFirst : locale;

export const patchDateFormatting = (realm: Realm): void => {
  // No locales, or an empty list, means the realm's default (the browser's
  // language).
  const realmDefault = new realm.Intl.DateTimeFormat().resolvedOptions().locale;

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
  realm.Intl.DateTimeFormat = new Proxy(swappingLocales(realm.Intl.DateTimeFormat), {
    construct: (target, [locales, options], newTarget) =>
      Reflect.construct(target, [withDayFirst(locales), options], newTarget),
  });

  const date = realm.Date.prototype;
  date.toLocaleDateString = swappingLocales(date.toLocaleDateString);
  date.toLocaleTimeString = swappingLocales(date.toLocaleTimeString);
  date.toLocaleString = swappingLocales(date.toLocaleString);
};
