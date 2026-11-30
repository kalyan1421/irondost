/** Money, dates and phone numbers as partners read them. Everything is in IST, whatever the phone's timezone. */

export const IST = "Asia/Kolkata";

export type Locale = "en" | "te";
const intlLocale = (l: Locale) => (l === "te" ? "te-IN" : "en-IN");

const rupeeWhole = new Intl.NumberFormat("en-IN", { style: "currency", currency: "INR", maximumFractionDigits: 0 });
const rupeeExact = new Intl.NumberFormat("en-IN", {
  style: "currency",
  currency: "INR",
  minimumFractionDigits: 2,
  maximumFractionDigits: 2,
});

/** 125000 paise → "₹1,250"; 125050 → "₹1,250.50". Digits stay Latin in Telugu too, as on Indian price tags. */
export function rupees(paise: number): string {
  return paise % 100 === 0 ? rupeeWhole.format(paise / 100) : rupeeExact.format(paise / 100);
}

/** Today's date in IST as YYYY-MM-DD. */
export function istToday(now: Date = new Date()): string {
  return new Intl.DateTimeFormat("en-CA", { timeZone: IST }).format(now);
}

/** Adds whole days to a YYYY-MM-DD date. */
export function addDays(isoDate: string, days: number): string {
  const d = new Date(`${isoDate}T12:00:00Z`);
  d.setUTCDate(d.getUTCDate() + days);
  return d.toISOString().slice(0, 10);
}

/** "today" / "tomorrow" / "yesterday" when the date is one of those, else null. */
export function relativeDay(isoDate: string, today: string): "today" | "tomorrow" | "yesterday" | null {
  if (isoDate === today) return "today";
  if (isoDate === addDays(today, 1)) return "tomorrow";
  if (isoDate === addDays(today, -1)) return "yesterday";
  return null;
}

/** A YYYY-MM-DD business date as "Mon, 5 Oct". */
export function calendarDate(isoDate: string, locale: Locale = "en"): string {
  // Noon UTC is the same calendar day in IST, so no timezone surprises.
  return new Intl.DateTimeFormat(intlLocale(locale), {
    timeZone: IST,
    weekday: "short",
    day: "numeric",
    month: "short",
  }).format(new Date(`${isoDate}T12:00:00Z`));
}

/** A timestamp's time of day in IST: "2:45 pm". */
export function timeOfDay(value: string | Date, locale: Locale = "en"): string {
  return new Intl.DateTimeFormat(intlLocale(locale), { timeZone: IST, hour: "numeric", minute: "2-digit" }).format(
    new Date(value),
  );
}

/** "Mon, 5 Oct · 07:00–11:00" */
export function slotWindow(isoDate: string, slotLabel: string, locale: Locale = "en"): string {
  return `${calendarDate(isoDate, locale)} · ${slotLabel}`;
}

/** "+919876543210" → "+91 98765 43210". */
export function phone(e164: string | null | undefined): string {
  if (!e164) return "";
  const m = /^\+91(\d{5})(\d{5})$/.exec(e164);
  return m ? `+91 ${m[1]} ${m[2]}` : e164;
}

/** A tel: link for an E.164 or 10-digit Indian number ("79934 34932" → "tel:+917993434932"). */
export function telHref(num: string | null | undefined): string | undefined {
  if (!num) return undefined;
  const digits = num.replace(/[^\d+]/g, "");
  if (/^[6-9]\d{9}$/.test(digits)) return `tel:+91${digits}`;
  return digits ? `tel:${digits}` : undefined;
}

/** Seconds left as "4:05". Never negative. */
export function countdown(msLeft: number): string {
  const s = Math.max(0, Math.ceil(msLeft / 1000));
  return `${Math.floor(s / 60)}:${String(s % 60).padStart(2, "0")}`;
}
