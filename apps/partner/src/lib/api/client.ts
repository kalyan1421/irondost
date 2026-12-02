/**
 * A small fetch client for the IronDost API, with the admin's conventions: the Firebase ID token as the Bearer, and
 * every failure turned into an ApiError carrying the API's stable error `code`.
 *
 * The partner app only calls a dozen /v1/driver routes, so it uses plain typed calls (see partner-api.ts) rather than
 * openapi-fetch's path-typed client.
 */

export const API_URL = (process.env.NEXT_PUBLIC_API_URL ?? "http://localhost:4000").replace(/\/+$/, "");

let tokenProvider: () => Promise<string | null> = async () => null;

/** The auth provider registers how to get the current token (Firebase ID token, or a dev token locally). */
export function setTokenProvider(fn: () => Promise<string | null>): void {
  tokenProvider = fn;
}

export function getToken(): Promise<string | null> {
  return tokenProvider();
}

/** Error body the API returns: { statusCode, code, message, details? } (apps/api/src/common/errors.ts). */
export class ApiError extends Error {
  constructor(
    readonly status: number,
    readonly code: string,
    message: string,
    readonly details?: Record<string, unknown>,
  ) {
    super(message);
    this.name = "ApiError";
  }

  static from(status: number, body: unknown): ApiError {
    const b = (body ?? {}) as { code?: string; message?: string | string[]; details?: Record<string, unknown> };
    // Validation errors arrive as an array of messages.
    const message = Array.isArray(b.message) ? b.message.join(". ") : (b.message ?? `Request failed (${status})`);
    return new ApiError(status, b.code ?? `HTTP_${status}`, message, b.details);
  }
}

/** A request still unanswered after this long is given up, so a screen never spins forever on a bad connection. */
export const REQUEST_TIMEOUT_MS = 20_000;
export const SLOW_NETWORK_MESSAGE = "Slow network, try again.";

type Method = "GET" | "POST" | "PUT";

export async function request<T>(
  method: Method,
  path: string,
  opts: { body?: unknown; query?: Record<string, string | undefined> } = {},
): Promise<T> {
  const url = new URL(`${API_URL}/v1${path}`);
  for (const [k, v] of Object.entries(opts.query ?? {})) if (v !== undefined) url.searchParams.set(k, v);

  const headers: Record<string, string> = { Accept: "application/json" };
  const token = await tokenProvider();
  if (token) headers.Authorization = `Bearer ${token}`;
  // A FormData body (a photo upload) sets its own multipart Content-Type with the boundary.
  const form = opts.body instanceof FormData;
  if (opts.body !== undefined && !form) headers["Content-Type"] = "application/json";

  let res: Response;
  try {
    res = await fetch(url, {
      method,
      headers,
      body: opts.body === undefined ? undefined : form ? (opts.body as FormData) : JSON.stringify(opts.body),
      cache: "no-store",
      signal: AbortSignal.timeout(REQUEST_TIMEOUT_MS),
    });
  } catch (err) {
    if ((err as { name?: unknown } | null)?.name === "TimeoutError") throw new ApiError(0, "TIMEOUT", SLOW_NETWORK_MESSAGE);
    throw new ApiError(0, "NETWORK", "Cannot reach the server. Check your connection.");
  }

  const text = await res.text();
  let data: unknown = undefined;
  if (text) {
    try {
      data = JSON.parse(text);
    } catch {
      data = undefined;
    }
  }
  if (!res.ok) throw ApiError.from(res.status, data);
  return data as T;
}
