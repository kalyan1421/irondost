"use client";

import { useRouter } from "next/navigation";
import { useEffect } from "react";
import { BottomNav } from "@/components/bottom-nav";
import { LocationExplainer } from "@/components/location-explainer";
import { OfferOverlay } from "@/components/offers";
import { Spinner } from "@/components/ui";
import { useI18n } from "@/i18n/i18n-provider";
import { unlockAudioOnFirstTouch } from "@/lib/alert";
import { useAuth } from "@/lib/auth/auth-provider";
import { OnlineProvider } from "@/lib/online";

/** Every signed-in screen: sign-in guard, bottom nav, the New job overlay and the online/location machinery. */
export default function SignedInLayout({ children }: { children: React.ReactNode }) {
  const { state } = useAuth();
  const { t } = useI18n();
  const router = useRouter();

  useEffect(() => {
    if (state.status === "signedOut") router.replace("/sign-in");
  }, [state.status, router]);

  useEffect(() => unlockAudioOnFirstTouch(), []);

  if (state.status !== "signedIn") {
    return (
      <main className="flex min-h-dvh items-center justify-center">
        <Spinner label={t.common.loading} />
      </main>
    );
  }

  return (
    <OnlineProvider>
      <main className="mx-auto min-h-dvh max-w-md px-4 pb-28 pt-4">{children}</main>
      <BottomNav />
      <OfferOverlay />
      <LocationExplainer />
    </OnlineProvider>
  );
}
