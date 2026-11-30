import { describe, expect, it } from "vitest";
import { addDays, calendarDate, countdown, istToday, phone, relativeDay, rupees, slotWindow, telHref, timeOfDay } from "./format";

describe("rupees", () => {
  it("formats paise as whole rupees with Indian grouping", () => {
    expect(rupees(125000)).toBe("₹1,250");
    expect(rupees(0)).toBe("₹0");
    expect(rupees(12345600)).toBe("₹1,23,456");
  });

  it("keeps paise when there are any", () => {
    expect(rupees(125050)).toBe("₹1,250.50");
    expect(rupees(5)).toBe("₹0.05");
  });
});

describe("IST dates", () => {
  it("takes today's date in IST, not UTC", () => {
    // 20:00 UTC on 30 Nov is 01:30 on 1 Dec in IST.
    expect(istToday(new Date("2026-11-30T20:00:00Z"))).toBe("2026-12-01");
    expect(istToday(new Date("2026-11-30T10:00:00Z"))).toBe("2026-11-30");
  });

  it("moves across month and year ends", () => {
    expect(addDays("2026-11-30", 1)).toBe("2026-12-01");
    expect(addDays("2026-12-31", 1)).toBe("2027-01-01");
    expect(addDays("2026-03-01", -1)).toBe("2026-02-28");
  });

  it("names today, tomorrow and yesterday", () => {
    expect(relativeDay("2026-11-30", "2026-11-30")).toBe("today");
    expect(relativeDay("2026-12-01", "2026-11-30")).toBe("tomorrow");
    expect(relativeDay("2026-11-29", "2026-11-30")).toBe("yesterday");
    expect(relativeDay("2026-12-02", "2026-11-30")).toBeNull();
  });

  it("shows a business date and its slot", () => {
    expect(calendarDate("2026-11-30")).toBe("Mon, 30 Nov");
    expect(slotWindow("2026-11-30", "07:00–11:00")).toBe("Mon, 30 Nov · 07:00–11:00");
  });

  it("shows a time of day in IST", () => {
    expect(timeOfDay("2026-11-30T09:15:00Z").toLowerCase()).toBe("2:45 pm");
  });

  it("formats Telugu dates with Telugu names", () => {
    expect(calendarDate("2026-11-30", "te")).not.toBe(calendarDate("2026-11-30", "en"));
  });
});

describe("phone numbers", () => {
  it("groups an Indian number", () => {
    expect(phone("+919876543210")).toBe("+91 98765 43210");
    expect(phone(null)).toBe("");
  });

  it("makes a dialable tel: link from the support number as staff type it", () => {
    expect(telHref("79934 34932")).toBe("tel:+917993434932");
    expect(telHref("+919876543210")).toBe("tel:+919876543210");
    expect(telHref("")).toBeUndefined();
  });
});

describe("countdown", () => {
  it("shows minutes and seconds left, never negative", () => {
    expect(countdown(125_000)).toBe("2:05");
    expect(countdown(400)).toBe("0:01");
    expect(countdown(-5_000)).toBe("0:00");
  });
});
