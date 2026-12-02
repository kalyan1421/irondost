import { QueryClient, QueryClientProvider } from "@tanstack/react-query";
import { render, type RenderResult } from "@testing-library/react";
import { vi } from "vitest";
import { I18nProvider } from "@/i18n/i18n-provider";
import type { Offer } from "@/lib/api/types";

/** Test-only helpers for component tests: a fake API behind `fetch`, and the app's providers. */

export interface SentRequest {
  method: string;
  /** Path after /v1, e.g. "/driver/offers/of1/accept". */
  path: string;
  query: Record<string, string>;
  body: unknown;
  headers: Record<string, string>;
}

/** What a route handler returns: a JSON body (200), or an explicit status and body. */
export type Reply = { status: number; body?: unknown } | unknown;
type Handler = (req: SentRequest) => Reply | Promise<Reply>;

const isReply = (r: unknown): r is { status: number; body?: unknown } =>
  typeof r === "object" && r !== null && "status" in r && typeof (r as { status: unknown }).status === "number" && Object.keys(r).every((k) => k === "status" || k === "body");

/** An API error body as apps/api sends it. */
export function apiError(status: number, code: string, message = code, details?: Record<string, unknown>) {
  return { status, body: { statusCode: status, code, message, ...(details ? { details } : {}) } };
}

/**
 * Stubs global fetch with routes keyed "METHOD /path" (path after /v1). Unknown routes answer 404 NOT_FOUND.
 * Returns every request the app sent, in order.
 */
export function mockApi(routes: Record<string, Handler>) {
  const requests: SentRequest[] = [];
  const fetchMock = vi.fn(async (input: RequestInfo | URL, init?: RequestInit) => {
    const url = new URL(input instanceof Request ? input.url : String(input));
    const req: SentRequest = {
      method: init?.method ?? "GET",
      path: url.pathname.replace(/^\/v1/, ""),
      query: Object.fromEntries(url.searchParams),
      body: typeof init?.body === "string" ? JSON.parse(init.body) : undefined,
      headers: (init?.headers ?? {}) as Record<string, string>,
    };
    requests.push(req);
    const handler = routes[`${req.method} ${req.path}`];
    const out = handler ? await handler(req) : apiError(404, "NOT_FOUND");
    const { status, body } = isReply(out) ? out : { status: 200, body: out };
    return new Response(body === undefined ? null : JSON.stringify(body), {
      status,
      headers: { "Content-Type": "application/json" },
    });
  });
  vi.stubGlobal("fetch", fetchMock);
  return {
    requests,
    sent: (method: string, path: string) => requests.filter((r) => r.method === method && r.path === path),
  };
}

export function testQueryClient(): QueryClient {
  return new QueryClient({
    defaultOptions: { queries: { retry: false, staleTime: 0, gcTime: Infinity }, mutations: { retry: false } },
  });
}

export function renderWithProviders(ui: React.ReactElement, queryClient = testQueryClient()): RenderResult & { queryClient: QueryClient } {
  const result = render(
    <I18nProvider>
      <QueryClientProvider client={queryClient}>{ui}</QueryClientProvider>
    </I18nProvider>,
  );
  return { ...result, queryClient };
}

/** Every key the app invalidated, as JSON, so tests can check which lists refresh. */
export function spyInvalidations(queryClient: QueryClient): string[] {
  const seen: string[] = [];
  const original = queryClient.invalidateQueries.bind(queryClient);
  vi.spyOn(queryClient, "invalidateQueries").mockImplementation((filters, options) => {
    seen.push(JSON.stringify(filters?.queryKey));
    return original(filters, options);
  });
  return seen;
}

export function offer(over: Partial<Offer> = {}): Offer {
  return {
    offerId: "of1",
    orderId: "o1",
    orderNumber: "ID001042",
    leg: "PICKUP",
    expiresAt: new Date(Date.now() + 90_000).toISOString(),
    distanceKm: 2.4,
    area: "Banjara Hills",
    pincode: "500034",
    date: "2026-12-01",
    slot: "MORNING",
    slotLabel: "07:00–11:00",
    itemCount: 6,
    totalPaise: 45_000,
    paymentMethod: "COD",
    ...over,
  };
}
