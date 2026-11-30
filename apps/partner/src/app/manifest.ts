import type { MetadataRoute } from "next";
import brand from "@laundry/brand/tokens/brand.json";

export const dynamic = "force-static";

/** Installable on the home screen; opens full screen like an app. Icons are copied from packages/brand/icons/web. */
export default function manifest(): MetadataRoute.Manifest {
  return {
    name: "IronDost Partner",
    short_name: "Partner",
    description: "Pickups and deliveries for IronDost delivery partners.",
    id: "/",
    start_url: "/",
    scope: "/",
    display: "standalone",
    orientation: "portrait",
    background_color: brand.colors.white.hex,
    theme_color: brand.colors.royal.hex,
    lang: "en",
    icons: [
      { src: "/icons/icon-192.png", sizes: "192x192", type: "image/png", purpose: "any" },
      { src: "/icons/icon-512.png", sizes: "512x512", type: "image/png", purpose: "any" },
      { src: "/icons/icon-maskable-512.png", sizes: "512x512", type: "image/png", purpose: "maskable" },
    ],
  };
}
