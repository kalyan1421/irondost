"use client";

import { useMutation, useQueryClient } from "@tanstack/react-query";
import { createContext, useCallback, useContext, useEffect, useRef, useState } from "react";
import { keys, partnerApi } from "./api/partner-api";
import { useMe } from "./queries";

/** How often the location goes to the API while online and the page is visible (the API wants 30–60 s). */
export const LOCATION_EVERY_MS = 60_000;

export type LocationState = "unknown" | "asking" | "granted" | "denied" | "unavailable";

interface OnlineValue {
  isOnline: boolean;
  /** The API call to switch is in flight. */
  switching: boolean;
  switchError: unknown;
  location: LocationState;
  /** Show the short "why we need your location" explanation before the browser's own prompt. */
  explainLocation: boolean;
  setOnline: (next: boolean) => void;
  /** The partner read the explanation: ask the browser, then go online. */
  confirmLocation: () => void;
  dismissLocation: () => void;
}

const OnlineContext = createContext<OnlineValue | null>(null);

async function permissionState(): Promise<PermissionState | null> {
  try {
    const p = await navigator.permissions?.query({ name: "geolocation" });
    return p?.state ?? null;
  } catch {
    return null;
  }
}

function currentPosition(): Promise<GeolocationPosition> {
  return new Promise((resolve, reject) =>
    navigator.geolocation.getCurrentPosition(resolve, reject, {
      enableHighAccuracy: true,
      maximumAge: 30_000,
      timeout: 20_000,
    }),
  );
}

/**
 * The Online / Offline switch and the location heartbeat. A web page cannot send its location in the background, so
 * it only goes while the partner is online and this page is visible; admin shows "Stale location" otherwise.
 */
export function OnlineProvider({ children }: { children: React.ReactNode }) {
  const queryClient = useQueryClient();
  const me = useMe();
  const serverOnline = me.data?.driver?.isOnline ?? false;
  const [optimistic, setOptimistic] = useState<boolean | null>(null);
  const isOnline = optimistic ?? serverOnline;
  const [location, setLocation] = useState<LocationState>("unknown");
  const [explainLocation, setExplainLocation] = useState(false);
  const sending = useRef(false);

  const mutation = useMutation({
    mutationFn: (next: boolean) => partnerApi.setOnline(next),
    onMutate: (next) => setOptimistic(next),
    onError: () => setOptimistic(null),
    onSuccess: async () => {
      await queryClient.invalidateQueries({ queryKey: keys.me });
      setOptimistic(null);
    },
  });

  const sendLocation = useCallback(async () => {
    if (sending.current || typeof navigator === "undefined" || !navigator.geolocation) return;
    sending.current = true;
    try {
      const pos = await currentPosition();
      setLocation("granted");
      await partnerApi.sendLocation(pos.coords.latitude, pos.coords.longitude);
    } catch (err) {
      // 1 = PERMISSION_DENIED; 2 and 3 = no fix or timed out.
      const geo = err as GeolocationPositionError;
      if (geo && typeof geo.code === "number") setLocation(geo.code === 1 ? "denied" : "unavailable");
      // An API failure is retried on the next beat.
    } finally {
      sending.current = false;
    }
  }, []);

  // Learn the permission state up front so a denied permission shows its banner straight away.
  useEffect(() => {
    void permissionState().then((s) => {
      if (s === "granted") setLocation("granted");
      else if (s === "denied") setLocation("denied");
    });
  }, []);

  // The heartbeat: now, then every minute while online and visible.
  useEffect(() => {
    if (!isOnline || mutation.isPending) return;
    let timer: ReturnType<typeof setInterval> | undefined;
    const start = () => {
      if (document.visibilityState !== "visible" || timer) return;
      void sendLocation();
      timer = setInterval(() => void sendLocation(), LOCATION_EVERY_MS);
    };
    const stop = () => {
      if (timer) clearInterval(timer);
      timer = undefined;
    };
    const onVisibility = () => (document.visibilityState === "visible" ? start() : stop());
    start();
    document.addEventListener("visibilitychange", onVisibility);
    return () => {
      stop();
      document.removeEventListener("visibilitychange", onVisibility);
    };
  }, [isOnline, mutation.isPending, sendLocation]);

  const setOnline = useCallback(
    (next: boolean) => {
      if (next && location === "unknown") {
        setExplainLocation(true);
        return;
      }
      mutation.mutate(next);
    },
    [location, mutation],
  );

  const confirmLocation = useCallback(() => {
    setExplainLocation(false);
    setLocation("asking");
    // The browser prompt happens inside the first position request; the heartbeat then keeps going.
    void currentPosition()
      .then(() => setLocation("granted"))
      .catch((err: GeolocationPositionError) =>
        setLocation(err?.code === 1 ? "denied" : "unavailable"),
      )
      .finally(() => mutation.mutate(true));
  }, [mutation]);

  const dismissLocation = useCallback(() => setExplainLocation(false), []);

  const value: OnlineValue = {
    isOnline,
    switching: mutation.isPending,
    switchError: mutation.error,
    location,
    explainLocation,
    setOnline,
    confirmLocation,
    dismissLocation,
  };
  return <OnlineContext.Provider value={value}>{children}</OnlineContext.Provider>;
}

export function useOnline(): OnlineValue {
  const ctx = useContext(OnlineContext);
  if (!ctx) throw new Error("useOnline must be used inside OnlineProvider");
  return ctx;
}
