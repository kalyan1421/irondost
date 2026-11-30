"use client";

import { createContext, useCallback, useContext, useEffect, useMemo, useState } from "react";
import type { Locale } from "@/lib/format";
import { en, type Dictionary } from "./en";
import { te } from "./te";

const DICTIONARIES: Record<Locale, Dictionary> = { en, te };
const STORAGE_KEY = "irondost.partner.lang";

interface I18nValue {
  lang: Locale;
  t: Dictionary;
  setLang: (lang: Locale) => void;
}

const I18nContext = createContext<I18nValue | null>(null);

function readSaved(): Locale | null {
  try {
    const v = window.localStorage.getItem(STORAGE_KEY);
    return v === "en" || v === "te" ? v : null;
  } catch {
    return null;
  }
}

export function I18nProvider({ children }: { children: React.ReactNode }) {
  // The static HTML is English; the saved choice applies straight after the first paint.
  const [lang, setLangState] = useState<Locale>("en");

  useEffect(() => {
    const saved = readSaved();
    // eslint-disable-next-line react-hooks/set-state-in-effect -- localStorage is only readable after hydration.
    if (saved && saved !== "en") setLangState(saved);
  }, []);

  useEffect(() => {
    document.documentElement.lang = lang;
  }, [lang]);

  const setLang = useCallback((next: Locale) => {
    setLangState(next);
    try {
      window.localStorage.setItem(STORAGE_KEY, next);
    } catch {}
  }, []);

  const value = useMemo(() => ({ lang, t: DICTIONARIES[lang], setLang }), [lang, setLang]);
  return <I18nContext.Provider value={value}>{children}</I18nContext.Provider>;
}

export function useI18n(): I18nValue {
  const ctx = useContext(I18nContext);
  if (!ctx) throw new Error("useI18n must be used inside I18nProvider");
  return ctx;
}
