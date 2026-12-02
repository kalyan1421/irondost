import { afterEach, describe, expect, it, vi } from "vitest";
import { en } from "@/i18n/en";
import { describeError } from "../errors";
import { ApiError, REQUEST_TIMEOUT_MS, request } from "./client";

afterEach(() => vi.restoreAllMocks());

describe("request timeout", () => {
  it("sends every call with a 20 second deadline", async () => {
    const timeout = vi.spyOn(AbortSignal, "timeout");
    const fetchSpy = vi.spyOn(globalThis, "fetch").mockResolvedValue(new Response('{"ok":true}', { status: 200 }));
    await expect(request("GET", "/driver/me")).resolves.toEqual({ ok: true });
    expect(REQUEST_TIMEOUT_MS).toBe(20_000);
    expect(timeout).toHaveBeenCalledWith(20_000);
    expect(fetchSpy.mock.calls[0][1]?.signal).toBe(timeout.mock.results[0].value);
  });

  it("turns a call that runs out of time into a TIMEOUT error saying the network is slow", async () => {
    vi.spyOn(AbortSignal, "timeout").mockImplementation(() => {
      const controller = new AbortController();
      setTimeout(() => controller.abort(new DOMException("The operation timed out.", "TimeoutError")), 5);
      return controller.signal;
    });
    vi.spyOn(globalThis, "fetch").mockImplementation(
      (_input, init) =>
        new Promise<Response>((_resolve, reject) => {
          init?.signal?.addEventListener("abort", () => reject(init.signal?.reason));
        }),
    );
    const err = await request("GET", "/driver/jobs").catch((e: unknown) => e);
    expect(err).toBeInstanceOf(ApiError);
    expect(err).toMatchObject({ status: 0, code: "TIMEOUT", message: "Slow network, try again." });
    expect(describeError(err, en).message).toBe(en.errors.TIMEOUT);
  });

  it("still reports a dropped connection as NETWORK", async () => {
    vi.spyOn(globalThis, "fetch").mockRejectedValue(new TypeError("Failed to fetch"));
    await expect(request("GET", "/driver/jobs")).rejects.toMatchObject({ code: "NETWORK" });
  });
});
