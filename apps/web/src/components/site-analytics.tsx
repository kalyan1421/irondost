"use client";

import { usePathname } from "next/navigation";
import { useEffect, useRef } from "react";
import { gtag, isPrivatePath, startGoogleTag, tapFor } from "@/lib/analytics";
import { site } from "@/lib/site";

/** Counts page views and store and WhatsApp taps. Does nothing until a measurement ID is configured (lib/site.ts). */
export function SiteAnalytics() {
  const pathname = usePathname();
  /** The last page counted. Null until the tag has started. */
  const counted = useRef<string | null>(null);

  useEffect(() => {
    if (!site.gaId || isPrivatePath(window.location.pathname)) return;
    const page = window.location.origin + window.location.pathname + window.location.search;
    if (counted.current === page) return;
    if (counted.current === null) startGoogleTag(site.gaId);
    // Moving between pages does not reload the site, so each later page view is sent from here.
    else gtag("event", "page_view", { page_location: page, page_referrer: counted.current, page_title: document.title });
    counted.current = page;
  }, [pathname]);

  useEffect(() => {
    // One listener for the whole site, so every store and WhatsApp link is counted wherever it is added.
    const onClick = (e: MouseEvent) => {
      if (counted.current === null || !(e.target instanceof Element)) return;
      const link = e.target.closest<HTMLAnchorElement>("a[href]");
      const tap = link && tapFor(link.href);
      if (tap) gtag("event", tap.event, { ...tap.params, page_location: counted.current });
    };
    document.addEventListener("click", onClick, true);
    return () => document.removeEventListener("click", onClick, true);
  }, []);

  return null;
}
