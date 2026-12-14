/**
 * A small fetch stub for the typed API client. Tests register replies by method and path
 * ("POST /v1/admin/orders/:id/refunds") and read back the requests a screen sent.
 */
import { vi } from "vitest";

export interface SentRequest {
  method: string;
  path: string;
  /** The query string, without the leading ?. */
  query: string;
  body: unknown;
}

export type Reply = { status?: number; body?: unknown };
type Handler = (req: SentRequest, params: Record<string, string>) => Reply | Promise<Reply>;

const routes: { method: string; pattern: RegExp; keys: string[]; handler: Handler }[] = [];
export const requests: SentRequest[] = [];

function compile(path: string) {
  const keys: string[] = [];
  const source = path.replace(/:(\w+)/g, (_, key: string) => {
    keys.push(key);
    return "([^/]+)";
  });
  return { pattern: new RegExp(`^${source}$`), keys };
}

/** Registers a reply for `METHOD /path/:param`. A later registration for the same route wins. */
export function onApi(route: string, reply: Reply | Handler): void {
  const [method, path] = route.split(" ");
  const handler: Handler = typeof reply === "function" ? reply : () => reply;
  routes.unshift({ method, ...compile(path), handler });
}

/** A JSON error as the API sends it: { statusCode, code, message }. */
export function apiError(status: number, code: string, message: string): Reply {
  return { status, body: { statusCode: status, code, message } };
}

/** A reply held until `release()` is called, to keep a request in flight. */
export function held(reply: Reply = { body: {} }) {
  let release!: () => void;
  const done = new Promise<void>((resolve) => {
    release = resolve;
  });
  const handler: Handler = async () => {
    await done;
    return reply;
  };
  return { handler, release };
}

/** Requests sent to `METHOD /path` (exact path, no query string). */
export function sent(method: string, path: string): SentRequest[] {
  return requests.filter((r) => r.method === method && r.path === path);
}

export function resetApi(): void {
  routes.length = 0;
  requests.length = 0;
}

function json(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json" } });
}

export function installFetchStub(): void {
  vi.stubGlobal("fetch", async (input: RequestInfo | URL, init?: RequestInit) => {
    const request = input instanceof Request ? input : new Request(input, init);
    const url = new URL(request.url);
    const text = request.method === "GET" || request.method === "HEAD" ? "" : await request.text();
    const req: SentRequest = { method: request.method, path: url.pathname, query: url.search.slice(1), body: text ? JSON.parse(text) : undefined };
    requests.push(req);
    for (const route of routes) {
      if (route.method !== req.method) continue;
      const match = route.pattern.exec(req.path);
      if (!match) continue;
      const params = Object.fromEntries(route.keys.map((k, i) => [k, decodeURIComponent(match[i + 1])]));
      const { status = 200, body = {} } = await route.handler(req, params);
      return json(status, body);
    }
    return json(404, { statusCode: 404, code: "NO_STUB", message: `No stub for ${req.method} ${req.path}` });
  });
}
