import { act, renderHook, waitFor } from "@testing-library/react";
import { QueryClientProvider } from "@tanstack/react-query";
import { afterEach, describe, expect, it, vi } from "vitest";
import { mockApi, testQueryClient } from "@/test/harness";
import { useActiveTasks, useHistoryTasks, useOffers, useOrder, useSummary } from "./queries";

vi.mock("@/lib/auth/auth-provider", () => ({ useAuth: () => ({ state: { status: "signedOut" } }) }));

function renderQuery<T>(hook: () => T) {
  const queryClient = testQueryClient();
  return renderHook(hook, {
    wrapper: ({ children }) => <QueryClientProvider client={queryClient}>{children}</QueryClientProvider>,
  });
}

afterEach(() => {
  vi.useRealTimers();
});

describe("partner queries", () => {
  it("reads active and finished jobs with the right scope", async () => {
    const api = mockApi({ "GET /driver/tasks": () => [] });
    const active = renderQuery(() => useActiveTasks());
    const history = renderQuery(() => useHistoryTasks());
    await waitFor(() => expect(active.result.current.isSuccess && history.result.current.isSuccess).toBe(true));
    expect(api.requests.map((r) => r.query.scope).sort()).toEqual(["active", "history"]);
  });

  it("asks for one day's summary", async () => {
    const api = mockApi({ "GET /driver/summary": () => ({ date: "2026-12-01" }) });
    const { result } = renderQuery(() => useSummary("2026-12-01"));
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(api.sent("GET", "/driver/summary")[0].query).toEqual({ date: "2026-12-01" });
  });

  it("does not ask for an order without an id", async () => {
    const api = mockApi({});
    const { result } = renderQuery(() => useOrder(null));
    await act(async () => {});
    expect(result.current.fetchStatus).toBe("idle");
    expect(api.requests).toHaveLength(0);
  });

  it("surfaces the API's error code on a failed read", async () => {
    mockApi({ "GET /driver/orders/o9": () => ({ status: 404, body: { statusCode: 404, code: "NOT_FOUND", message: "Order not found" } }) });
    const { result } = renderQuery(() => useOrder("o9"));
    await waitFor(() => expect(result.current.isError).toBe(true));
    expect(result.current.error).toMatchObject({ status: 404, code: "NOT_FOUND" });
  });

  it("re-reads offers every 30 seconds while live updates are down", async () => {
    vi.useFakeTimers({ shouldAdvanceTime: true });
    const api = mockApi({ "GET /driver/offers": () => [] });
    const { result } = renderQuery(() => useOffers());
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(api.sent("GET", "/driver/offers")).toHaveLength(1);

    await act(async () => {
      await vi.advanceTimersByTimeAsync(30_000);
    });
    await waitFor(() => expect(api.sent("GET", "/driver/offers")).toHaveLength(2));
  });
});
