/**
 * What every page says about where we pick up. The served PIN codes and distance live in the admin (Business settings, Service area)
 * and change there, so pages name LB Nagar and send people to the app instead of listing places or kilometres.
 */
export const areaLine = "We pick up around LB Nagar, Hyderabad. Add your address in the IronDost app and it tells you straight away if we come to you.";

/** Neighbourhoods with their own landing page at /laundry/<area>. Not the full service area: see areaLine. */
const localities = [
  { pin: "500074", names: ["LB Nagar"] },
  { pin: "500060", names: ["Dilsukhnagar", "Chaitanyapuri"] },
  { pin: "500035", names: ["Saroornagar", "Kothapet", "HUDA Complex"] },
  { pin: "500068", names: ["Mansoorabad", "Nagole", "Bandlaguda"] },
  { pin: "500070", names: ["Vanasthalipuram"] },
  { pin: "500079", names: ["Karmanghat", "Champapet"] },
  { pin: "500059", names: ["Santosh Nagar", "Saidabad"] },
];

export const slugify = (name: string) =>
  name
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-|-$/g, "");

/** One landing page per locality name, at /laundry/<slug>. */
export type AreaPage = { slug: string; name: string; pin: string; samePin: string[] };

export const areaPages: AreaPage[] = localities.flatMap((l) =>
  l.names.map((name) => ({ slug: slugify(name), name, pin: l.pin, samePin: l.names.filter((n) => n !== name) })),
);

export const getAreaPage = (slug: string) => areaPages.find((a) => a.slug === slug);

/** schema.org areaServed: the neighbourhoods with a landing page, as Places. */
export const placeFor = (name: string, pin: string) => ({
  "@type": "Place",
  name: `${name}, Hyderabad`,
  address: { "@type": "PostalAddress", postalCode: pin, addressLocality: "Hyderabad", addressRegion: "Telangana", addressCountry: "IN" },
});

export const areaServed = areaPages.map((a) => placeFor(a.name, a.pin));
