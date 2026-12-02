"use client";

import { useQuery } from "@tanstack/react-query";
import { keys, partnerApi } from "./api/partner-api";
import { useRealtime } from "./realtime";

/** The shop's number when GET /v1/config has none (owner, release 2.2). */
export const SUPPORT_PHONE_FALLBACK = "79934 34932";

export function useActiveTasks() {
  const { pollInterval } = useRealtime();
  return useQuery({ queryKey: keys.activeTasks, queryFn: () => partnerApi.tasks("active"), refetchInterval: pollInterval });
}

export function useHistoryTasks() {
  return useQuery({ queryKey: keys.historyTasks, queryFn: () => partnerApi.tasks("history") });
}

export function useOffers() {
  const { pollInterval } = useRealtime();
  return useQuery({ queryKey: keys.offers, queryFn: partnerApi.offers, refetchInterval: pollInterval });
}

export function useOrder(id: string | null) {
  const { pollInterval } = useRealtime();
  return useQuery({
    queryKey: keys.order(id ?? ""),
    queryFn: () => partnerApi.order(id!),
    enabled: Boolean(id),
    refetchInterval: pollInterval,
  });
}

export function useSummary(date: string) {
  return useQuery({ queryKey: keys.summary(date), queryFn: () => partnerApi.summary(date) });
}

/** The cash the partner holds and their handovers (GET /driver/cash). */
export function useCash() {
  const { pollInterval } = useRealtime();
  // The shop confirms a handover from admin, which sends no live event to this app: check every minute anyway.
  return useQuery({ queryKey: keys.cash, queryFn: partnerApi.cash, refetchInterval: pollInterval || 60_000 });
}

export function useRoute(date: string) {
  const { pollInterval } = useRealtime();
  return useQuery({ queryKey: keys.route(date), queryFn: () => partnerApi.route(date), refetchInterval: pollInterval });
}

export function useMe() {
  return useQuery({ queryKey: keys.me, queryFn: partnerApi.me, staleTime: 60_000 });
}

/** The shop's support number: from settings, else the fallback. */
export function useSupportPhone(): string {
  const { data } = useQuery({ queryKey: keys.config, queryFn: partnerApi.config, staleTime: 10 * 60_000 });
  return data?.supportPhone || SUPPORT_PHONE_FALLBACK;
}
