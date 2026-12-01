import { fileURLToPath } from "node:url";
import { defineConfig } from "vitest/config";

const alias = { "@": fileURLToPath(new URL("./src", import.meta.url)) };
// IST formatting must not depend on the machine running the tests.
const env = { TZ: "UTC" };

export default defineConfig({
  resolve: { alias },
  test: {
    projects: [
      // Pure helpers in src/lib: plain Node.
      { resolve: { alias }, test: { name: "unit", include: ["src/**/*.test.ts"], environment: "node", env } },
      // Components and flows (*.test.tsx): a browser-like DOM.
      {
        resolve: { alias },
        test: {
          name: "dom",
          include: ["src/**/*.test.tsx"],
          environment: "jsdom",
          env,
          setupFiles: ["./src/test/setup.ts"],
        },
      },
    ],
  },
});
