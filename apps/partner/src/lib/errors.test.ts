import { describe, expect, it } from "vitest";
import { en } from "@/i18n/en";
import { te } from "@/i18n/te";
import { ApiError } from "./api/client";
import { describeError } from "./errors";

const api = (status: number, body: unknown) => ApiError.from(status, body);

describe("describeError", () => {
  it("explains a refused partner sign-in plainly", () => {
    expect(describeError(api(403, { code: "NOT_REGISTERED", message: "x" }), en).message).toBe(
      "This number isn't registered as a partner. Ask the shop to add you.",
    );
    expect(describeError(api(403, { code: "WRONG_APP", message: "x" }), en).code).toBe("WRONG_APP");
    const disabled = describeError(api(403, { code: "ACCOUNT_DISABLED", message: "x" }), en);
    expect(disabled.message).toBe(en.errors.ACCOUNT_DISABLED);
    expect(disabled.callShop).toBe(true);
  });

  it("counts the delivery-code tries left", () => {
    const v = describeError(api(422, { code: "DELIVERY_CODE_WRONG", message: "Wrong code", details: { attemptsLeft: 3 } }), en);
    expect(v).toMatchObject({ code: "DELIVERY_CODE_WRONG", attemptsLeft: 3, message: "Wrong code. 3 tries left." });
    expect(describeError(api(422, { code: "DELIVERY_CODE_WRONG", details: { attemptsLeft: 1 } }), en).message).toBe(
      "Wrong code. 1 try left.",
    );
    expect(describeError(api(422, { code: "DELIVERY_CODE_WRONG" }), en)).toMatchObject({
      attemptsLeft: undefined,
      message: en.deliver.wrongCodePlain,
    });
  });

  it("sends a locked code to the shop", () => {
    const v = describeError(api(423, { code: "DELIVERY_CODE_LOCKED", message: "Locked" }), en);
    expect(v).toMatchObject({
      code: "DELIVERY_CODE_LOCKED",
      callShop: true,
      message: "Too many wrong codes. Call the shop to finish this delivery.",
    });
    // The fifth wrong code (422 with no tries left) locks it too.
    expect(describeError(api(422, { code: "DELIVERY_CODE_WRONG", details: { attemptsLeft: 0 } }), en)).toMatchObject({
      code: "DELIVERY_CODE_LOCKED",
      callShop: true,
    });
    // A bare 423 means the same thing.
    expect(describeError(api(423, {}), en).code).toBe("DELIVERY_CODE_LOCKED");
  });

  it("names the cash still due", () => {
    const v = describeError(api(400, { code: "PAYMENT_DUE", message: "x", details: { amountDuePaise: 45000 } }), en);
    expect(v.message).toContain("₹450 is still due");
  });

  it("maps offer races and order changes", () => {
    expect(describeError(api(409, { code: "OFFER_TAKEN" }), en).message).toBe(en.errors.OFFER_TAKEN);
    expect(describeError(api(409, { code: "INVALID_TRANSITION" }), en).message).toBe(en.errors.INVALID_TRANSITION);
    expect(describeError(api(404, { code: "NOT_FOUND", message: "Order not found" }), en).message).toBe(en.errors.NOT_FOUND);
  });

  it("covers network, expiry, throttling and server failures", () => {
    expect(describeError(new ApiError(0, "NETWORK", "offline"), en).message).toBe(en.errors.NETWORK);
    expect(describeError(api(401, {}), en).code).toBe("UNAUTHORIZED");
    expect(describeError(api(429, {}), en).code).toBe("RATE_LIMITED");
    expect(describeError(api(502, {}), en).message).toBe(en.errors.SERVER);
  });

  it("falls back to the API's own words, then a generic message", () => {
    expect(describeError(api(409, { code: "SOMETHING_NEW", message: "Plain words from the API" }), en).message).toBe(
      "Plain words from the API",
    );
    expect(describeError(new Error("boom"), en).message).toBe(en.errors.generic);
  });

  it("speaks Telugu when the partner chose it", () => {
    expect(describeError(api(403, { code: "NOT_REGISTERED" }), te).message).toBe(te.errors.NOT_REGISTERED);
    expect(describeError(api(422, { code: "DELIVERY_CODE_WRONG", details: { attemptsLeft: 2 } }), te).message).toBe(
      te.deliver.wrongCode(2),
    );
  });
});

describe("dictionaries", () => {
  const shape = (o: object): unknown =>
    Object.fromEntries(
      Object.entries(o).map(([k, v]) => [k, v && typeof v === "object" ? shape(v) : typeof v]),
    );

  it("Telugu has every English string, and nothing extra", () => {
    expect(shape(te)).toEqual(shape(en));
  });
});
