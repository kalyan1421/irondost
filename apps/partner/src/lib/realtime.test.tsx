import { act, render, screen } from "@testing-library/react";
import { QueryClientProvider } from "@tanstack/react-query";
import { beforeEach, describe, expect, it, vi } from "vitest";
import { testQueryClient, spyInvalidations } from "@/test/harness";
import { setTokenProvider } from "./api/client";
import { POLL_MS, RealtimeProvider, useRealtime } from "./realtime";

/** A stand-in for the Socket.IO client: tests fire server events by name. */
const sockets = vi.hoisted(() => {
  type Listener = (...args: unknown[]) => void;
  class FakeSocket {
    listeners = new Map<string, Listener[]>();
    disconnected = false;
    constructor(
      readonly url: string,
      readonly opts: { path: string; transports: string[]; auth: (cb: (data: unknown) => void) => void },
    ) {}
    on(event: string, fn: Listener) {
      this.listeners.set(event, [...(this.listeners.get(event) ?? []), fn]);
      return this;
    }
    fire(event: string, ...args: unknown[]) {
      for (const fn of this.listeners.get(event) ?? []) fn(...args);
    }
    disconnect() {
      this.disconnected = true;
    }
  }
  return { FakeSocket, all: [] as InstanceType<typeof FakeSocket>[] };
});

vi.mock("socket.io-client", () => ({
  io: (url: string, opts: ConstructorParameters<typeof sockets.FakeSocket>[1]) => {
    const s = new sockets.FakeSocket(url, opts);
    sockets.all.push(s);
    return s;
  },
}));

const auth = vi.hoisted(() => ({ status: "signedIn" as "signedIn" | "signedOut" }));
vi.mock("@/lib/auth/auth-provider", () => ({ useAuth: () => ({ state: { status: auth.status } }) }));

function Probe() {
  const { connected, pollInterval } = useRealtime();
  return <p>{connected ? "live" : `polling every ${pollInterval}`}</p>;
}

function setup() {
  const queryClient = testQueryClient();
  const invalidated = spyInvalidations(queryClient);
  const view = render(
    <QueryClientProvider client={queryClient}>
      <RealtimeProvider>
        <Probe />
      </RealtimeProvider>
    </QueryClientProvider>,
  );
  const socket = sockets.all.at(-1)!;
  const fire = (event: string, ...args: unknown[]) => act(() => socket?.fire(event, ...args));
  return { ...view, socket, invalidated, fire };
}

const k = (...keys: unknown[][]) => keys.map((key) => JSON.stringify(key));

beforeEach(() => {
  sockets.all.length = 0;
  auth.status = "signedIn";
});

describe("RealtimeProvider", () => {
  it("does not connect until the partner is signed in", () => {
    auth.status = "signedOut";
    setup();
    expect(sockets.all).toHaveLength(0);
    expect(screen.getByText(`polling every ${POLL_MS}`)).toBeInTheDocument();
  });

  it("connects to /v1/realtime over a websocket with the partner's token", async () => {
    setTokenProvider(async () => "id-token-123");
    const { socket } = setup();
    expect(socket.opts.path).toBe("/v1/realtime");
    expect(socket.opts.transports).toEqual(["websocket"]);
    const handshake = await new Promise((resolve) => socket.opts.auth(resolve));
    expect(handshake).toEqual({ token: "id-token-123" });
    setTokenProvider(async () => null);
  });

  it("polls every 30 s while down and stops polling once connected", () => {
    const { fire } = setup();
    expect(screen.getByText("polling every 30000")).toBeInTheDocument();
    fire("connect");
    expect(screen.getByText("live")).toBeInTheDocument();
    fire("disconnect");
    expect(screen.getByText("polling every 30000")).toBeInTheDocument();
    fire("connect");
    fire("connect_error");
    expect(screen.getByText("polling every 30000")).toBeInTheDocument();
  });

  it("a new offer refreshes the offers only", () => {
    const { fire, invalidated } = setup();
    fire("offer.created", { offerId: "of1" });
    expect(invalidated).toEqual(k(["offers"]));
  });

  it("a closed offer (taken, expired) refreshes the offers and the active jobs", () => {
    const { fire, invalidated } = setup();
    fire("offer.closed", { offerId: "of1" });
    expect(invalidated).toEqual(k(["offers"], ["tasks", "active"]));
  });

  it("an order update refreshes the lists, the day's totals, the offers, the cash, the route and that order", () => {
    const { fire, invalidated } = setup();
    fire("order.updated", { orderId: "o7" });
    expect(invalidated).toEqual(k(["tasks", "active"], ["tasks", "history"], ["summary"], ["offers"], ["cash"], ["route"], ["order", "o7"]));
  });

  it("an order update without an order id still refreshes the lists", () => {
    const { fire, invalidated } = setup();
    fire("order.updated", {});
    expect(invalidated).toEqual(k(["tasks", "active"], ["tasks", "history"], ["summary"], ["offers"], ["cash"], ["route"]));
  });

  it("refreshes everything after a reconnect, but not on the first connect", () => {
    const { fire, invalidated } = setup();
    fire("connect");
    expect(invalidated).toEqual([]);
    fire("disconnect");
    fire("connect");
    expect(invalidated).toEqual(k(["offers"], ["tasks", "active"], ["order"], ["summary"], ["cash"], ["route"]));
  });

  it("disconnects on sign-out (unmount)", () => {
    const { socket, unmount } = setup();
    unmount();
    expect(socket.disconnected).toBe(true);
  });
});
