// Runs each case in a fresh realm, as Steam's windows and Store pages are,
// so the patch never leaks into Node's own Date and Intl.
import assert from "node:assert/strict";
import { test } from "node:test";
import vm from "node:vm";
import { patchDateFormatting, type Realm } from "./day-first-dates.ts";

const patchedRealm = (): Realm => {
  const realm = vm.runInNewContext("({ Date, Intl })") as Realm;
  patchDateFormatting(realm);
  return realm;
};

const dayMonthYear = { day: "numeric", month: "short", year: "numeric", timeZone: "UTC" } as const;
const ninthOfDecember = Date.UTC(2026, 11, 9, 16, 23);

test("a plain English formatter puts the day first", () => {
  const { Intl } = patchedRealm();
  assert.equal(new Intl.DateTimeFormat("en", dayMonthYear).format(ninthOfDecember), "9 Dec 2026");
});

test("the Library's dates, formatted from Steam's preferred locales, put the day first", () => {
  const { Date } = patchedRealm();
  assert.equal(new Date(ninthOfDecember).toLocaleDateString(["en"], dayMonthYear), "9 Dec 2026");
});

test("plain English times use a 24-hour clock", () => {
  const { Date } = patchedRealm();
  const time = { hour: "numeric", minute: "2-digit", timeZone: "UTC" } as const;
  assert.equal(new Date(ninthOfDecember).toLocaleTimeString("en", time), "16:23");
});

test("a US English date and time is written day first, on a 24-hour clock", () => {
  const { Date } = patchedRealm();
  assert.equal(
    new Date(ninthOfDecember).toLocaleString("en-US", { timeZone: "UTC" }),
    "09/12/2026, 16:23:00",
  );
});

test("with no locale given, a US English default puts the day first", () => {
  const { Date } = patchedRealm();
  // The default comes from the process's LC_ALL, which the test script sets.
  assert.equal(new globalThis.Intl.DateTimeFormat().resolvedOptions().locale, "en-US", "run with LC_ALL=en_US.UTF-8");
  assert.equal(new Date(ninthOfDecember).toLocaleDateString(undefined, dayMonthYear), "9 Dec 2026");
});

test("a plain English formatter made without `new` puts the day first", () => {
  const { Intl } = patchedRealm();
  assert.equal(Intl.DateTimeFormat("en", dayMonthYear).format(ninthOfDecember), "9 Dec 2026");
});

test("other locales are formatted as asked", () => {
  const { Date } = patchedRealm();
  const date = new Date(ninthOfDecember);
  assert.equal(date.toLocaleDateString("fr", dayMonthYear), "9 déc. 2026");
  assert.equal(date.toLocaleDateString(["de"], dayMonthYear), "9. Dez. 2026");
  assert.equal(date.toLocaleDateString("en-CA", { timeZone: "UTC" }), "2026-12-09");
});

test("with an empty locale list, a US English default puts the day first", () => {
  const { Date } = patchedRealm();
  assert.equal(new Date(ninthOfDecember).toLocaleDateString([], dayMonthYear), "9 Dec 2026");
});

// The Store asks for English in the account's country (en-FR in Steam). Where
// ICU has no data for that country, it falls back to US English; Node's ICU
// lacks en-BR the way Steam's lacks en-FR.
test("the Store's English-in-your-country dates put the day first where ICU falls back to US English", () => {
  const { Date } = patchedRealm();
  assert.equal(new Date(ninthOfDecember).toLocaleDateString(["en-BR", "en-BR"], dayMonthYear), "9 Dec 2026");
});
