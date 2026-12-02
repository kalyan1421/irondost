"use client";

import { useQueryClient } from "@tanstack/react-query";
import { createContext, useContext, useEffect, useState } from "react";
import { io } from "socket.io-client";
import { API_URL, getToken } from "@/lib/api/client";
import { keys } from "@/lib/api/partner-api";
import { useAuth } from "@/lib/auth/auth-provider";

/** While the live connection is down, lists refresh on this interval instead. */
export const POLL_MS = 30_000;

const RealtimeContext = createContext<{ connected: boolean }>({ connected: false });

/**
 * Socket.IO at /v1/realtime (apps/api/src/realtime/realtime.gateway.ts), authenticated with the Firebase ID token
 * in the handshake. Each event refreshes only the lists it affects; screens poll every 30 s while it is down.
 */
export function RealtimeProvider({ children }: { children: React.ReactNode }) {
  const { state } = useAuth();
  const queryClient = useQueryClient();
  const [connected, setConnected] = useState(false);
  const signedIn = state.status === "signedIn";

  useEffect(() => {
    if (!signedIn) return;
    const socket = io(API_URL, {
      path: "/v1/realtime",
      transports: ["websocket"],
      auth: (cb) => {
        void getToken().then((token) => cb({ token }));
      },
    });
    const refresh = (...queryKeys: ReadonlyArray<readonly unknown[]>) => {
      for (const queryKey of queryKeys) void queryClient.invalidateQueries({ queryKey });
    };
    let connectedBefore = false;

    socket.on("connect", () => {
      setConnected(true);
      // Only a reconnect can have missed updates; the first connect follows a fresh load.
      if (connectedBefore) refresh(keys.offers, keys.activeTasks, ["order"], keys.summaryAll, keys.cash, ["route"]);
      connectedBefore = true;
    });
    socket.on("disconnect", () => setConnected(false));
    socket.on("connect_error", () => setConnected(false));

    socket.on("offer.created", () => refresh(keys.offers));
    socket.on("offer.closed", () => refresh(keys.offers, keys.activeTasks));
    socket.on("order.updated", (e: { orderId?: string }) => {
      refresh(keys.activeTasks, keys.historyTasks, keys.summaryAll, keys.offers, keys.cash, ["route"]);
      if (e?.orderId) refresh(keys.order(e.orderId));
    });

    return () => {
      socket.disconnect();
      setConnected(false);
    };
  }, [signedIn, queryClient]);

  return <RealtimeContext.Provider value={{ connected }}>{children}</RealtimeContext.Provider>;
}

export function useRealtime(): { connected: boolean; pollInterval: number | false } {
  const { connected } = useContext(RealtimeContext);
  return { connected, pollInterval: connected ? false : POLL_MS };
}
