import Link from "next/link";
import { StoreButtons } from "@/components/store-buttons";
import { areaServed, localities } from "@/lib/areas";
import { formatDate } from "@/lib/posts";
import { pricesUpdated, type PriceItem } from "@/lib/prices";
import { site } from "@/lib/site";

/** A service landing page (/ironing, /dry-cleaning): same layout as /laundry, driven by data so prices come from the rate card. */
export type ServicePageProps = {
  path: string;
  /** Short name for the breadcrumb and schema, e.g. "Ironing". */
  name: string;
  serviceType: string;
  description: string;
  h1: string;
  kicker: string;
  intro: string;
  image: { src: string; alt: string };
  covers: { heading: string; cards: { name: string; body: string }[]; after?: { text: string; bullets: string[] } };
  prices: { heading: string; items: PriceItem[] };
  how: { heading: string; steps: { title: string; body: string }[] };
  links: { href: string; label: string }[];
  faqs: { q: string; a: string }[];
  cta: string;
};

const rupees = (n: number) => `₹${n}`;
const now = (i: PriceItem) => i.offer ?? i.price;
const linkClass = "font-semibold text-royal underline-offset-4 hover:underline";

export function ServicePage(p: ServicePageProps) {
  const url = `${site.url}${p.path}`;
  const jsonLd = [
    {
      "@context": "https://schema.org",
      "@type": "Service",
      name: p.name,
      serviceType: p.serviceType,
      description: p.description,
      url,
      provider: { "@type": "DryCleaningOrLaundry", name: site.name, url: site.url, telephone: site.phone.tel },
      areaServed,
      hasOfferCatalog: {
        "@type": "OfferCatalog",
        name: `${p.name} prices`,
        itemListElement: p.prices.items.map((i) => ({
          "@type": "Offer",
          price: now(i),
          priceCurrency: "INR",
          itemOffered: { "@type": "Service", name: `${p.name}: ${i.name}` },
        })),
      },
    },
    {
      "@context": "https://schema.org",
      "@type": "FAQPage",
      mainEntity: p.faqs.map((f) => ({ "@type": "Question", name: f.q, acceptedAnswer: { "@type": "Answer", text: f.a } })),
    },
    {
      "@context": "https://schema.org",
      "@type": "BreadcrumbList",
      itemListElement: [
        { "@type": "ListItem", position: 1, name: "Home", item: `${site.url}/` },
        { "@type": "ListItem", position: 2, name: p.name, item: url },
      ],
    },
  ];

  return (
    <div className="mx-auto max-w-6xl px-4 py-14 sm:px-6 sm:py-20">
      <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: JSON.stringify(jsonLd).replace(/</g, "\\u003c") }} />
      {/* Split hero on md+: answer on the left, photo on the right; one column on phones. */}
      <div className="grid items-center gap-10 md:grid-cols-[1.15fr_0.85fr] md:gap-12">
        <div>
          <p className="text-sm font-semibold uppercase tracking-wide text-royal">{p.name} · LB Nagar, Hyderabad</p>
          <h1 className="mt-3 font-display text-4xl font-bold tracking-tight sm:text-5xl">{p.h1}</h1>
          <p className="mt-4 text-muted">{p.kicker}</p>
          <p className="mt-6 max-w-[65ch] text-xl leading-relaxed">{p.intro}</p>
          <div className="mt-8 flex flex-wrap gap-3">
            <a
              href="#service-prices"
              className="rounded-full bg-royal px-6 py-3 font-semibold text-white transition active:scale-[0.98]"
            >
              See {p.name.toLowerCase()} prices
            </a>
            <a
              href={`tel:${site.phone.tel}`}
              className="rounded-full px-6 py-3 font-semibold text-royal ring-1 ring-ring transition active:scale-[0.98]"
            >
              Call {site.phone.display}
            </a>
          </div>
        </div>
        <figure className="overflow-hidden rounded-3xl bg-mist">
          {/* eslint-disable-next-line @next/next/no-img-element -- static export, images are pre-sized WebP */}
          <img src={`/redesign/${p.image.src}.webp`} alt={p.image.alt} className="aspect-[4/3] w-full object-cover md:aspect-[4/5]" />
        </figure>
      </div>

      <div className="mx-auto max-w-3xl">

      <section className="mt-12" aria-labelledby="service-covers">
        <h2 id="service-covers" className="font-display text-2xl font-semibold">
          {p.covers.heading}
        </h2>
        <ul className="mt-4 grid gap-4 sm:grid-cols-2">
          {p.covers.cards.map((c) => (
            <li key={c.name} className="rounded-3xl bg-white p-6 ring-1 ring-ring">
              <h3 className="font-display text-xl font-semibold">{c.name}</h3>
              <p className="mt-2 text-lg leading-relaxed text-muted">{c.body}</p>
            </li>
          ))}
        </ul>
        {p.covers.after ? (
          <>
            <p className="mt-6 text-lg leading-relaxed">{p.covers.after.text}</p>
            <ul className="mt-3 list-disc space-y-2 pl-6 text-lg leading-relaxed marker:text-royal">
              {p.covers.after.bullets.map((t) => (
                <li key={t}>{t}</li>
              ))}
            </ul>
          </>
        ) : null}
      </section>

      <section className="mt-12" aria-labelledby="service-prices">
        <h2 id="service-prices" className="font-display text-2xl font-semibold">
          {p.prices.heading}
        </h2>
        <p className="mt-2 text-muted">
          Per piece · Updated <time dateTime={pricesUpdated}>{formatDate(pricesUpdated)}</time>
        </p>
        <table className="mt-4 w-full overflow-hidden rounded-2xl text-left text-lg ring-1 ring-ring">
          <thead className="bg-mist text-base">
            <tr>
              <th scope="col" className="px-5 py-3 font-semibold">
                Item
              </th>
              <th scope="col" className="px-5 py-3 text-right font-semibold">
                Price per piece
              </th>
            </tr>
          </thead>
          <tbody className="divide-y divide-ring">
            {p.prices.items.map((i) => (
              <tr key={i.name}>
                <td className="px-5 py-3">{i.name}</td>
                <td className="px-5 py-3 text-right font-semibold">
                  {i.offer ? (
                    <>
                      <span className="mr-2 text-base font-normal text-muted line-through">{rupees(i.price)}</span>
                      <span className="text-royal">{rupees(i.offer)}</span>
                    </>
                  ) : (
                    rupees(i.price)
                  )}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
        <p className="mt-3 text-muted">
          Prices per piece, the same as in the app.{" "}
          <Link href="/prices" className={linkClass}>
            All prices
          </Link>
        </p>
      </section>

      <section className="mt-12" aria-labelledby="service-how">
        <h2 id="service-how" className="font-display text-2xl font-semibold">
          {p.how.heading}
        </h2>
        <ol className="mt-4 space-y-4">
          {p.how.steps.map((st, i) => (
            <li key={st.title} className="flex gap-4">
              <span className="flex size-9 shrink-0 items-center justify-center rounded-full bg-royal font-semibold text-white">{i + 1}</span>
              <span>
                <span className="block text-lg font-semibold">{st.title}</span>
                <span className="block text-lg leading-relaxed text-muted">{st.body}</span>
              </span>
            </li>
          ))}
        </ol>
        <ul className="mt-4 space-y-2 text-lg leading-relaxed">
          {p.links.map((l) => (
            <li key={l.href}>
              <Link href={l.href} className={linkClass}>
                {l.label}
              </Link>
            </li>
          ))}
        </ul>
      </section>

      <section className="mt-12" aria-labelledby="service-areas">
        <h2 id="service-areas" className="font-display text-2xl font-semibold">
          Areas we serve
        </h2>
        <p className="mt-3 text-lg leading-relaxed">
          Within 6 km of LB Nagar Circle, in seven PIN codes. The app checks your address when you add it.{" "}
          <Link href="/blog/areas-we-serve-around-lb-nagar" className={linkClass}>
            More about our area
          </Link>
        </p>
        <ul className="mt-4 grid gap-3 sm:grid-cols-2">
          {localities.map((l) => (
            <li key={l.pin} className="rounded-2xl border border-ring p-5">
              <p className="font-display text-xl font-bold text-royal">{l.pin}</p>
              <p className="mt-1 text-lg">{l.names.join(", ")}</p>
            </li>
          ))}
        </ul>
      </section>

      <section className="mt-12" aria-labelledby="service-faq">
        <h2 id="service-faq" className="font-display text-2xl font-semibold">
          Questions
        </h2>
        <dl className="mt-3 space-y-5">
          {p.faqs.map((f) => (
            <div key={f.q}>
              <dt className="text-lg font-semibold">{f.q}</dt>
              <dd className="mt-1 text-lg leading-relaxed">{f.a}</dd>
            </div>
          ))}
        </dl>
      </section>

      <aside className="mt-14 rounded-3xl bg-ink p-7 text-white">
        <h2 className="font-display text-2xl font-semibold">{p.cta}</h2>
        <p className="mt-2 text-lg text-white/85">
          Get the app, or call or WhatsApp{" "}
          <a href={`tel:${site.phone.tel}`} className="font-semibold text-white underline underline-offset-4">
            {site.phone.display}
          </a>{" "}
          (second line 70329 90632).
        </p>
        <div className="mt-6">
          <StoreButtons onDark />
        </div>
      </aside>
      </div>
    </div>
  );
}
