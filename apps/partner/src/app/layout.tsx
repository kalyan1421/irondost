import type { Metadata, Viewport } from "next";
import { Figtree, Outfit } from "next/font/google";
import brand from "@laundry/brand/tokens/brand.json";
import { Providers } from "@/components/providers";
import "./globals.css";

const figtree = Figtree({ variable: "--font-figtree", subsets: ["latin"] });
const outfit = Outfit({ variable: "--font-outfit", subsets: ["latin"] });

export const metadata: Metadata = {
  title: { default: "IronDost Partner", template: "%s · IronDost Partner" },
  description: "Pickups and deliveries for IronDost delivery partners.",
  applicationName: "IronDost Partner",
  robots: { index: false, follow: false },
  appleWebApp: { capable: true, title: "Partner", statusBarStyle: "default" },
  formatDetection: { telephone: false },
};

export const viewport: Viewport = {
  themeColor: brand.colors.royal.hex,
  width: "device-width",
  initialScale: 1,
  viewportFit: "cover",
};

export default function RootLayout({ children }: LayoutProps<"/">) {
  return (
    <html lang="en" className={`${figtree.variable} ${outfit.variable} h-full antialiased`}>
      <body className="min-h-full bg-bg">
        <Providers>{children}</Providers>
      </body>
    </html>
  );
}
