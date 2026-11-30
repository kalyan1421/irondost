/*
 * IronDost Partner service worker: caches the app shell only, so the app opens from the home screen on a weak
 * connection. It never touches API calls (they go to another origin and are always live), Firebase sign-in, or
 * anything that is not a GET on this site.
 *
 * - Pages: network first, the cached shell when offline.
 * - /_next/static: content-hashed files, cache first.
 * Bump VERSION to drop every cached file.
 */
const VERSION = "partner-shell-v1";
const SHELL = ["/", "/sign-in", "/order", "/done", "/me", "/manifest.webmanifest", "/icons/icon-192.png"];
const MAX_STATIC = 120;

self.addEventListener("install", (event) => {
  event.waitUntil(
    caches
      .open(VERSION)
      .then((cache) => cache.addAll(SHELL))
      .then(() => self.skipWaiting()),
  );
});

self.addEventListener("activate", (event) => {
  event.waitUntil(
    caches
      .keys()
      .then((names) => Promise.all(names.filter((n) => n !== VERSION).map((n) => caches.delete(n))))
      .then(() => self.clients.claim()),
  );
});

async function trim(cache) {
  const keys = await cache.keys();
  const statics = keys.filter((r) => new URL(r.url).pathname.startsWith("/_next/static/"));
  for (const old of statics.slice(0, Math.max(0, statics.length - MAX_STATIC))) await cache.delete(old);
}

self.addEventListener("fetch", (event) => {
  const req = event.request;
  if (req.method !== "GET") return;
  const url = new URL(req.url);
  // Same-site only: the API, Firebase and Google Maps are never cached. /__/ is Firebase Hosting's reserved path.
  if (url.origin !== self.location.origin || url.pathname.startsWith("/__/")) return;

  if (req.mode === "navigate") {
    event.respondWith(
      fetch(req)
        .then((res) => {
          if (res.ok) {
            const copy = res.clone();
            void caches.open(VERSION).then((cache) => cache.put(url.pathname, copy));
          }
          return res;
        })
        .catch(async () => {
          const cache = await caches.open(VERSION);
          return (await cache.match(url.pathname)) || (await cache.match("/")) || Response.error();
        }),
    );
    return;
  }

  if (url.pathname.startsWith("/_next/static/")) {
    event.respondWith(
      caches.open(VERSION).then(async (cache) => {
        const hit = await cache.match(req);
        if (hit) return hit;
        const res = await fetch(req);
        if (res.ok) {
          await cache.put(req, res.clone());
          void trim(cache);
        }
        return res;
      }),
    );
  }
});
