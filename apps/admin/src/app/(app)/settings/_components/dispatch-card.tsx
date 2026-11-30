"use client";

import { useQuery, useQueryClient } from "@tanstack/react-query";
import { useState } from "react";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardDescription, CardFooter, CardHeader, CardTitle } from "@/components/ui/card";
import { Label } from "@/components/ui/label";
import { RadioGroup, RadioGroupItem } from "@/components/ui/radio-group";
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from "@/components/ui/select";
import { api, unwrap } from "@/lib/api/client";
import { useApiMutation } from "@/lib/api/mutation";
import type { BusinessSettings, DispatchMode } from "@/lib/api/types";
import { phone } from "@/lib/format";

const MODES: { value: DispatchMode; label: string; hint: string }[] = [
  {
    value: "OFFERS",
    label: "Offers",
    hint: "Online partners get a New job card and accept or reject it. The first to accept gets it.",
  },
  {
    value: "MANUAL",
    label: "Staff assign",
    hint: "No offers. Staff pick the partner for every pickup and delivery on the order page. Orders without one show under Needs a partner.",
  },
  {
    value: "SINGLE_PARTNER",
    label: "One partner",
    hint: "Every new pickup, and every delivery once the order is ready, goes straight to the partner chosen below. No accepting needed.",
  },
];

/**
 * Settings → Dispatch: how pickups and deliveries reach partners. Staff can still assign or reassign by hand on any order,
 * in every mode. Saved on its own, apart from the number fields below.
 */
export function DispatchCard({ settings, canEdit }: { settings: BusinessSettings; canEdit: boolean }) {
  const queryClient = useQueryClient();
  const [mode, setMode] = useState<DispatchMode>(settings.dispatchMode);
  const [partnerId, setPartnerId] = useState<string | null>(settings.singlePartnerId);
  const drivers = useQuery({ queryKey: ["drivers"], queryFn: () => unwrap(api.GET("/v1/admin/drivers")) });
  const active = (drivers.data ?? []).filter((d) => d.isActive);
  const saved = drivers.data?.find((d) => d.id === settings.singlePartnerId);

  const save = useApiMutation(
    () =>
      unwrap(
        api.PATCH("/v1/admin/settings", {
          body: { dispatchMode: mode, ...(mode === "SINGLE_PARTNER" ? { singlePartnerId: partnerId } : {}) },
        }),
      ),
    {
      success: "Dispatch saved",
      onSuccess: (data) => {
        queryClient.setQueryData(["settings"], data);
        setMode(data.dispatchMode);
        setPartnerId(data.singlePartnerId);
      },
    },
  );

  const dirty = mode !== settings.dispatchMode || (mode === "SINGLE_PARTNER" && partnerId !== settings.singlePartnerId);
  const missingPartner = mode === "SINGLE_PARTNER" && !partnerId;

  return (
    <Card className="max-w-4xl">
      <CardHeader>
        <CardTitle className="text-base">Dispatch</CardTitle>
        <CardDescription>
          How pickups and deliveries reach delivery partners. Staff can always assign or change the partner on an order, in every mode.
        </CardDescription>
      </CardHeader>
      <CardContent className="grid gap-5">
        <fieldset disabled={!canEdit || save.isPending} className="grid gap-3">
          <legend className="sr-only">Dispatch mode</legend>
          <RadioGroup value={mode} onValueChange={(v) => setMode(v as DispatchMode)} aria-label="Dispatch mode" className="grid gap-3">
            {MODES.map((m) => (
              <div key={m.value} className="flex items-start gap-3 rounded-lg border p-3">
                <RadioGroupItem id={`dispatch-${m.value}`} value={m.value} aria-describedby={`dispatch-${m.value}-hint`} className="mt-0.5" />
                <div className="grid gap-0.5">
                  <Label htmlFor={`dispatch-${m.value}`}>{m.label}</Label>
                  <p id={`dispatch-${m.value}-hint`} className="text-xs text-muted-foreground">
                    {m.hint}
                  </p>
                </div>
              </div>
            ))}
          </RadioGroup>
          {mode === "SINGLE_PARTNER" ? (
            <div className="grid max-w-sm gap-1.5">
              <Label htmlFor="dispatch-partner">Partner</Label>
              <Select value={partnerId ?? ""} onValueChange={(v) => setPartnerId(v || null)}>
                <SelectTrigger id="dispatch-partner" aria-describedby="dispatch-partner-hint">
                  <SelectValue placeholder={drivers.isLoading ? "Loading partners…" : "Choose a partner"} />
                </SelectTrigger>
                <SelectContent>
                  {active.map((d) => (
                    <SelectItem key={d.id} value={d.id}>
                      {d.name ?? "Unnamed partner"} · {phone(d.phone)}
                    </SelectItem>
                  ))}
                  {partnerId && saved && !saved.isActive ? (
                    <SelectItem value={saved.id}>{saved.name ?? "Unnamed partner"} (inactive)</SelectItem>
                  ) : null}
                </SelectContent>
              </Select>
              <p id="dispatch-partner-hint" className="text-xs text-muted-foreground">
                {active.length === 0 && drivers.data
                  ? "Add an active partner under Delivery partners first."
                  : "Only active partners can be chosen. If this partner is turned off, new orders wait for staff and show under Needs a partner."}
              </p>
              {settings.dispatchMode === "SINGLE_PARTNER" && saved && !saved.isActive ? (
                <p className="text-xs text-destructive">This partner is turned off: orders are waiting for staff. Choose another partner.</p>
              ) : null}
            </div>
          ) : null}
        </fieldset>
      </CardContent>
      {canEdit ? (
        <CardFooter className="justify-end gap-3">
          <Button
            type="button"
            variant="ghost"
            disabled={!dirty || save.isPending}
            onClick={() => {
              setMode(settings.dispatchMode);
              setPartnerId(settings.singlePartnerId);
            }}
          >
            Discard
          </Button>
          <Button type="button" disabled={!dirty || missingPartner || save.isPending} onClick={() => save.mutate()}>
            {save.isPending ? "Saving…" : "Save dispatch"}
          </Button>
        </CardFooter>
      ) : null}
    </Card>
  );
}
