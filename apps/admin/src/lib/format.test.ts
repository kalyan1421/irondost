import { describe, expect, it } from "vitest";
import { paiseToInput, rupees, toPaise } from "./format";

describe("money helpers", () => {
  it("toPaise accepts rupees with up to two decimals and rejects anything else", () => {
    expect(toPaise("15")).toBe(1500);
    expect(toPaise(" 49.5 ")).toBe(4950);
    expect(toPaise("0.29")).toBe(29); // no float drift (0.29 * 100 = 28.999…)
    expect(toPaise("1.005")).toBeNull();
    expect(toPaise("-5")).toBeNull();
    expect(toPaise("1,000")).toBeNull();
    expect(toPaise("")).toBeNull();
  });

  it("paiseToInput round-trips through toPaise", () => {
    for (const paise of [0, 1, 99, 1500, 4950, 123456]) expect(toPaise(paiseToInput(paise))).toBe(paise);
    expect(paiseToInput(null)).toBe("");
  });

  it("rupees drops decimals only for whole rupees", () => {
    expect(rupees(150000)).toBe("₹1,500");
    expect(rupees(4950)).toBe("₹49.50");
  });
});
