import assert from "node:assert/strict";
import { test } from "node:test";
import { isPrivatePath, tapFor } from "./analytics.ts";

const play = "https://play.google.com/store/apps/details?id=com.irondost.customer";

test("a plain Play Store link counts with no labels", () => {
  assert.deepEqual(tapFor(play), { event: "play_store_tap", params: {} });
});

test("a Play Store link reports its install labels", () => {
  const referrer = encodeURIComponent("utm_source=ig&utm_medium=get_page&utm_campaign=reel-ironing");
  assert.deepEqual(tapFor(`${play}&referrer=${referrer}`), {
    event: "play_store_tap",
    params: { install_source: "ig", install_campaign: "reel-ironing" },
  });
});

test("App Store and WhatsApp links count", () => {
  assert.equal(tapFor("https://apps.apple.com/in/app/irondost-laundry-ironing/id6819166862")?.event, "app_store_tap");
  assert.equal(tapFor("https://wa.me/917993434932?text=Hi")?.event, "whatsapp_tap");
});

test("other links do not count", () => {
  for (const href of ["https://irondost.in/prices", "tel:+917993434932", "mailto:a@b.in", "https://example.com/?u=wa.me", ""]) {
    assert.equal(tapFor(href), null, href);
  }
});

test("invite and order pages are private, everything else is not", () => {
  for (const p of ["/r", "/r/RAVI50", "/o", "/o/abc123"]) assert.equal(isPrivatePath(p), true, p);
  for (const p of ["/", "/offers", "/prices", "/robots.txt", "/laundry/lb-nagar"]) assert.equal(isPrivatePath(p), false, p);
});
