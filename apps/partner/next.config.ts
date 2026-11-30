import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  // Plain files in `out/`, served by Firebase Hosting (site irondost-partner). Everything is fetched in the browser:
  // no server components that fetch, no route handlers, no middleware. The order page uses /order?id=… for that.
  output: "export",
  // There is no image server in a static export; the logos are SVG and the icons already sized.
  images: { unoptimized: true },
  poweredByHeader: false,
};

export default nextConfig;
