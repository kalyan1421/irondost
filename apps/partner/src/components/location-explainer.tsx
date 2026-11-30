"use client";

import { MapPin } from "lucide-react";
import { useI18n } from "@/i18n/i18n-provider";
import { useOnline } from "@/lib/online";
import { Button, Sheet } from "./ui";

/** The short "why" shown once before the browser asks for location permission. */
export function LocationExplainer() {
  const { t } = useI18n();
  const { explainLocation, confirmLocation, dismissLocation } = useOnline();
  return (
    <Sheet
      open={explainLocation}
      title={t.online.locationTitle}
      description={
        <span className="flex gap-3">
          <MapPin aria-hidden className="mt-0.5 size-5 shrink-0 text-primary" />
          {t.online.locationBody}
        </span>
      }
      onClose={dismissLocation}
    >
      <Button onClick={confirmLocation}>{t.online.locationContinue}</Button>
      <Button variant="ghost" onClick={dismissLocation}>
        {t.common.cancel}
      </Button>
    </Sheet>
  );
}

/** Banner when location is blocked or GPS is off, shown under the switch while online. */
export function LocationBanner() {
  const { t } = useI18n();
  const { isOnline, location } = useOnline();
  if (!isOnline) return null;
  if (location === "denied") return <BannerText text={t.online.locationDenied} />;
  if (location === "unavailable") return <BannerText text={t.online.locationUnavailable} />;
  return null;
}

function BannerText({ text }: { text: string }) {
  return (
    <div role="alert" className="flex gap-3 rounded-xl border border-warning/30 bg-warning-soft px-4 py-3 text-[15px] font-medium text-warning">
      <MapPin aria-hidden className="mt-0.5 size-5 shrink-0" />
      <span>{text}</span>
    </div>
  );
}
