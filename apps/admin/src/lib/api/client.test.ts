import { afterEach, describe, expect, it, vi } from "vitest";
import { apiError, onApi } from "@/test/api";
import { api, ApiError, errorMessage, explainErrors, fetchWithTimeout, REQUEST_TIMEOUT_MS, unwrap } from "./client";

describe("ApiError.from", () => {
  it("keeps the API's code and message", () => {
    const err = ApiError.from(409, { statusCode: 409, code: "ORDER_CHANGED", message: "The order changed." });
    expect(err).toMatchObject({ status: 409, code: "ORDER_CHANGED", message: "The order changed." });
  });

  it("joins validation messages and falls back to HTTP_<status> without a code", () => {
    const err = ApiError.from(400, { message: ["amountPaise must be positive", "note is too short"] });
    expect(err.code).toBe("HTTP_400");
    expect(err.message).toBe("amountPaise must be positive. note is too short");
  });

  it("still gives a message for an empty body", () => {
    expect(ApiError.from(502, undefined).message).toBe("Request failed (502)");
  });
});

describe("unwrap", () => {
  it("returns the data of a successful call", async () => {
    onApi("GET /v1/admin/drivers", { body: [{ id: "drv_1" }] });
    await expect(unwrap(api.GET("/v1/admin/drivers"))).resolves.toEqual([{ id: "drv_1" }]);
  });

  it("throws an ApiError carrying the refusal's code", async () => {
    onApi("POST /v1/admin/orders/:id/refunds", apiError(409, "REFUND_EXCEEDS_PAID", "More than was paid."));
    const call = unwrap(
      api.POST("/v1/admin/orders/{id}/refunds", { params: { path: { id: "ord_1" } }, body: { amountPaise: 1, method: "CASH", note: "abc" } }),
    );
    await expect(call).rejects.toMatchObject({ status: 409, code: "REFUND_EXCEEDS_PAID", message: "More than was paid." });
  });

  it("turns a network failure into a NETWORK error", async () => {
    await expect(unwrap(Promise.reject(new TypeError("Failed to fetch")))).rejects.toMatchObject({ status: 0, code: "NETWORK" });
  });
});

describe("explainErrors", () => {
  it("swaps in a clearer message for a listed code and leaves others alone", async () => {
    const changed = Promise.reject(new ApiError(409, "ORDER_CHANGED", "conflict"));
    await expect(explainErrors(changed, { ORDER_CHANGED: "Someone else changed this order." })).rejects.toMatchObject({
      code: "ORDER_CHANGED",
      message: "Someone else changed this order.",
    });
    const other = Promise.reject(new ApiError(400, "BAD", "raw"));
    await expect(explainErrors(other, { ORDER_CHANGED: "x" })).rejects.toMatchObject({ message: "raw" });
  });

  it("errorMessage reads any thrown value", () => {
    expect(errorMessage(new ApiError(400, "X", "From the API"))).toBe("From the API");
    expect(errorMessage(new Error("Plain"))).toBe("Plain");
    expect(errorMessage("weird")).toBe("Something went wrong");
  });
});

describe("request timeout", () => {
  afterEach(() => vi.restoreAllMocks());

  /** A server that never answers: the request only ends when its signal aborts. */
  function neverAnswers() {
    return vi.spyOn(globalThis, "fetch").mockImplementation(
      (_input, init) =>
        new Promise<Response>((_resolve, reject) => {
          init?.signal?.addEventListener("abort", () => reject(init.signal?.reason));
        }),
    );
  }

  it("gives up after 20 seconds by default", async () => {
    const timeout = vi.spyOn(AbortSignal, "timeout");
    const fetchSpy = vi.spyOn(globalThis, "fetch").mockResolvedValue(new Response("[]", { status: 200 }));
    await fetchWithTimeout(new Request("http://api.test/v1/admin/drivers"));
    expect(REQUEST_TIMEOUT_MS).toBe(20_000);
    expect(timeout).toHaveBeenCalledWith(20_000);
    expect(fetchSpy.mock.calls[0][1]?.signal).toBeDefined();
  });

  it("turns a request that runs out of time into a TIMEOUT error with a clear message", async () => {
    neverAnswers();
    await expect(fetchWithTimeout(new Request("http://api.test/v1/admin/drivers"), 5)).rejects.toMatchObject({
      status: 0,
      code: "TIMEOUT",
      message: "Slow network, try again.",
    });
  });

  it("surfaces the timeout through unwrap as an ApiError", async () => {
    vi.spyOn(globalThis, "fetch").mockRejectedValue(new DOMException("The operation timed out.", "TimeoutError"));
    const call = unwrap(api.GET("/v1/admin/drivers"));
    await expect(call).rejects.toBeInstanceOf(ApiError);
    await expect(unwrap(api.GET("/v1/admin/drivers"))).rejects.toMatchObject({ code: "TIMEOUT", message: "Slow network, try again." });
  });
});
