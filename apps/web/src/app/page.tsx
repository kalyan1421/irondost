import { Layers, MapPin, MessageCircle, Phone as PhoneIcon, Shirt, Sparkles, WashingMachine } from "lucide-react";
import type { Metadata } from "next";
import Link from "next/link";
import { GuideCards } from "@/components/guide-cards";
import { Journey } from "@/components/journey/journey";
import { StoreButtons } from "@/components/store-buttons";
import { areaServed, localities } from "@/lib/areas";
import { priceList } from "@/lib/prices";
import { site } from "@/lib/site";

const title = "Dry Cleaning and Wash & Fold Pickup in LB Nagar, Hyderabad";
const description =
  "Dry cleaning for sarees, suits and sherwanis, and Wash & Fold laundry from ₹25 a piece, picked up from your door in LB Nagar, Dilsukhnagar, Nagole, Vanasthalipuram and nearby. Wash & Iron and ironing too. Book a pickup in the app.";

export const metadata: Metadata = {
  title: { absolute: `${title} | ${site.name}` },
  description,
  alternates: { canonical: "/" },
  openGraph: { title: `${title} | ${site.name}`, description },
};

const steps = [
  { title: "Choose your clothes", body: "Dry cleaning, Wash & Fold, Wash & Iron or ironing. A rough count is fine." },
  { title: "Pick a window", body: "7 to 11 am, 11 am to 4 pm or 4 to 8 pm, every day." },
  { title: "Hand over at your door", body: "Give your bag to the partner. If we find a different number of pieces, the app asks you to approve the new total." },
  { title: "Back at your door", body: "Laundry in about 2 days, dry cleaning in about 4, ironing the next day. Pay online or in cash." },
];

const from = (slug: string) => {
  const prices = priceList.find((c) => c.slug === slug)?.items.map((i) => i.offer ?? i.price) ?? [];
  return prices.length ? `from ₹${Math.min(...prices)}` : "";
};

/** Dry cleaning and Wash & Fold lead (owner, 30 November 2026): they are the two featured cards. */
const services = [
  {
    icon: Sparkles,
    name: "Dry cleaning",
    price: from("dry-cleaning"),
    body: "Sarees (plain, silk, pattu and heavy work), suits, blazers, sherwanis, lehengas, sweaters and jackets. Back in about 4 days.",
    href: "/prices#prices-dry-cleaning",
    link: "Dry cleaning prices",
    featured: true,
  },
  {
    icon: Layers,
    name: "Wash & Fold",
    price: from("wash-and-fold"),
    body: "Everyday clothes, towels and bedsheets, washed, dried and folded, with no ironing. Priced per piece, back in about 2 days.",
    href: "/laundry",
    link: "Wash & Fold prices",
    featured: true,
  },
  {
    icon: WashingMachine,
    name: "Wash & Iron",
    price: from("wash-and-iron"),
    body: "Shirts, trousers, kurtas and bedsheets washed, ironed and packed, ready to wear. Blankets, quilts and curtains too.",
    href: "/laundry",
    link: "Laundry prices",
    featured: false,
  },
  {
    icon: Shirt,
    name: "Ironing",
    price: from("ironing"),
    body: "Shirts, trousers, kurtas and sarees pressed and brought back the next day.",
    href: "/prices#prices-ironing",
    link: "Ironing prices",
    featured: false,
  },
];

const faqs = [
  {
    q: "Who washes my laundry?",
    a: "We do, in IronDost's own machines. The owner checks every load by hand before it goes back to you.",
  },
  {
    q: "When will my clothes come back?",
    a: "Wash & Fold and Wash & Iron in about 2 days, dry cleaning and blankets in about 4 days, ironing the next day. When you book, the app only offers delivery windows that fit the slowest service in your order.",
  },
  { q: "Is pickup free?", a: "Yes, pickup and drop is free on orders of ₹200 or more. Orders below ₹200 pay a ₹30 pickup charge, and the app shows it before you confirm." },
  { q: "How do I pay?", a: "Online with UPI, cards or netbanking, or in cash when your clothes are delivered. You choose at checkout." },
  { q: "Can I cancel?", a: "Yes, in the app until your clothes are picked up. After pickup, call us and we'll help." },
  {
    q: "What if something is damaged or missing?",
    a: "Tell us within 48 hours of delivery, with your order number. We'll look into it and offer a repair, a replacement or a refund.",
  },
  {
    q: "How do refunds work?",
    a: "If you paid online and the order is cancelled, or we agree a refund, it goes back to the payment method you used within 7 to 14 business days.",
  },
];

const whatsapp = `https://wa.me/${site.phone.tel.replace(/\D/g, "")}?text=${encodeURIComponent("Hi IronDost, I'd like to book a pickup.")}`;

const jsonLd = {
  "@context": "https://schema.org",
  "@type": "DryCleaningOrLaundry",
  name: site.name,
  description: site.description,
  url: site.url,
  logo: `${site.url}/brand/irondost-mark.svg`,
  image: `${site.url}/redesign/hero-suit-cover.webp`,
  telephone: site.phone.tel,
  email: site.email,
  address: { "@type": "PostalAddress", ...site.address },
  geo: { "@type": "GeoCoordinates", ...site.geo },
  areaServed: [{ "@type": "City", name: "Hyderabad" }, ...areaServed],
  foundingDate: "2026-11-01",
  paymentAccepted: "UPI, credit card, debit card, cash",
  // Business hours (10:00-21:00, every day). Pickup windows are separate and are not listed here.
  openingHours: "Mo-Su 10:00-21:00",
  openingHoursSpecification: {
    "@type": "OpeningHoursSpecification",
    dayOfWeek: ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"],
    opens: "10:00",
    closes: "21:00",
  },
  hasOfferCatalog: {
    "@type": "OfferCatalog",
    name: "Services",
    itemListElement: [
      { "@type": "Offer", itemOffered: { "@type": "Service", name: "Laundry: wash and iron", url: `${site.url}/laundry` } },
      { "@type": "Offer", itemOffered: { "@type": "Service", name: "Ironing", url: `${site.url}/prices` } },
      { "@type": "Offer", itemOffered: { "@type": "Service", name: "Dry cleaning", url: `${site.url}/prices` } },
    ],
  },
  // TODO: add the Google Business Profile maps URL here once it is known (no public share URL yet).
  sameAs: [site.playStoreUrl, site.appStoreUrl, site.instagramUrl, site.youtubeUrl].filter(Boolean),
  parentOrganization: { "@type": "Organization", name: site.company },
};

/** Real app screens (14 Nov captures) in a phone frame. Screens without prices only, until prices are confirmed. */
function AppPhones() {
  const frame = "overflow-hidden rounded-[2rem] border-[6px] border-ink bg-ink shadow-2xl shadow-ink/30";
  return (
    <>
      <div className={`${frame} w-1/2`}>
        {/* eslint-disable-next-line @next/next/no-img-element -- static export */}
        <img src="/redesign/screen-welcome.webp" alt="The IronDost app's welcome screen: fresh clothes, back at your door." width={540} height={1169} className="block h-auto w-full rounded-[1.6rem]" loading="lazy" />
      </div>
      <div className={`${frame} mb-8 w-1/2`}>
        {/* eslint-disable-next-line @next/next/no-img-element -- static export */}
        <img src="/redesign/screen-schedule.webp" alt="Choosing a pickup window and a delivery time in the IronDost app." width={540} height={1169} className="block h-auto w-full rounded-[1.6rem]" loading="lazy" />
      </div>
    </>
  );
}

export default function HomePage() {
  return (
    <>
      <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: JSON.stringify(jsonLd).replace(/</g, "\\u003c") }} />

      <Journey phones={<AppPhones />} />

      {/* Book */}
      <section id="book" className="on-dark relative scroll-mt-16 bg-ink text-white">
        <span id="download" className="absolute -top-16" aria-hidden />
        <div className="mx-auto grid max-w-6xl gap-12 px-4 py-20 sm:px-6 sm:py-28 lg:grid-cols-[1.2fr_1fr] lg:items-center">
          <div>
            <h2 className="font-display text-5xl font-bold tracking-tight sm:text-6xl">Book a pickup</h2>
            <p className="mt-5 max-w-xl text-xl leading-relaxed text-white/85">
              {site.name} picks up your laundry from your door around LB Nagar, Hyderabad, washes it in our own machines and brings
              it back ironed and checked by hand. Ironing and dry cleaning too. Book in the app in a minute, see every price before you confirm, and pay online or in
              cash at delivery.
            </p>
            <div className="mt-9">
              <StoreButtons onDark />
            </div>
          </div>
          <div className="rounded-3xl bg-white/[0.06] p-7 ring-1 ring-white/15">
            <p className="font-display text-2xl font-semibold">Rather talk to us?</p>
            <ul className="mt-5 space-y-3 text-lg">
              <li>
                <a href={whatsapp} className="inline-flex min-h-11 items-center gap-3 font-semibold text-white underline-offset-4 hover:underline">
                  <MessageCircle aria-hidden className="size-6 text-sun" />
                  WhatsApp {site.phone.display}
                </a>
              </li>
              <li>
                <a href={`tel:${site.phone.tel}`} className="inline-flex min-h-11 items-center gap-3 font-semibold text-white underline-offset-4 hover:underline">
                  <PhoneIcon aria-hidden className="size-6 text-sun" />
                  Call {site.phone.display}
                </a>
              </li>
              <li className="text-white/75">Second line: 70329 90632</li>
            </ul>
          </div>
        </div>
      </section>

      {/* How it works */}
      <section id="how-it-works" className="mx-auto max-w-6xl scroll-mt-16 px-4 py-20 sm:px-6 sm:py-28">
        <h2 className="font-display text-4xl font-bold tracking-tight sm:text-5xl">How booking works</h2>
        <ol className="mt-12 grid gap-8 sm:grid-cols-2 lg:grid-cols-4">
          {steps.map((s, i) => (
            <li key={s.title}>
              <span aria-hidden className="font-display text-5xl font-bold text-royal">
                {i + 1}
              </span>
              <h3 className="mt-3 font-display text-2xl font-semibold">{s.title}</h3>
              <p className="mt-2 text-lg leading-relaxed text-muted">{s.body}</p>
            </li>
          ))}
        </ol>
      </section>

      {/* Services */}
      <section id="services" className="scroll-mt-16 bg-chrome">
        <div className="mx-auto max-w-6xl px-4 py-20 sm:px-6 sm:py-28">
          <h2 className="font-display text-4xl font-bold tracking-tight sm:text-5xl">What we do</h2>
          <p className="mt-4 max-w-2xl text-xl text-muted">Prices are per piece and shown in the app before you book.</p>
          <ul className="mt-12 grid gap-6 md:grid-cols-2">
            {services.map(({ icon: Icon, name, price, body, href, link, featured }) => (
              <li key={name} className={featured ? "rounded-3xl bg-royal p-8 text-white" : "rounded-3xl bg-white p-8 ring-1 ring-ring"}>
                <span className={`flex size-14 items-center justify-center rounded-2xl ${featured ? "bg-white/15 text-white" : "bg-mist text-royal"}`}>
                  <Icon aria-hidden className="size-7" />
                </span>
                <h3 className="mt-6 font-display text-2xl font-semibold">
                  {name}
                  {price && <span className={`ml-3 text-lg font-medium ${featured ? "text-white/80" : "text-muted"}`}>{price}</span>}
                </h3>
                <p className={`mt-2 text-lg leading-relaxed ${featured ? "text-white/90" : "text-muted"}`}>{body}</p>
                <Link
                  href={href}
                  className={`mt-4 inline-block font-semibold underline-offset-4 hover:underline ${featured ? "text-white underline" : "text-royal"}`}
                >
                  {link}
                </Link>
              </li>
            ))}
          </ul>
        </div>
      </section>

      {/* Areas */}
      <section id="areas" className="mx-auto max-w-6xl scroll-mt-16 px-4 py-20 sm:px-6 sm:py-28">
        <div className="flex items-start gap-5">
          <span className="hidden size-14 shrink-0 items-center justify-center rounded-2xl bg-mist text-royal sm:flex">
            <MapPin aria-hidden className="size-7" />
          </span>
          <div>
            <h2 className="font-display text-4xl font-bold tracking-tight sm:text-5xl">Areas we serve around LB Nagar</h2>
            <p className="mt-4 max-w-3xl text-xl text-muted">
              Within 6 km of LB Nagar Circle, in seven PIN codes. The app checks your address when you add it.{" "}
              <Link href="/blog/areas-we-serve-around-lb-nagar" className="font-semibold text-royal underline-offset-4 hover:underline">
                More about our area
              </Link>
            </p>
          </div>
        </div>
        <ul className="mt-10 grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
          {localities.map((l) => (
            <li key={l.pin} className="rounded-2xl border border-ring p-5">
              <p className="font-display text-xl font-bold text-royal">{l.pin}</p>
              <p className="mt-1 text-lg">{l.names.join(", ")}</p>
            </li>
          ))}
        </ul>
      </section>

      {/* FAQ */}
      <section id="faq" className="scroll-mt-16 bg-chrome">
        <div className="mx-auto max-w-3xl px-4 py-20 sm:px-6 sm:py-28">
          <h2 className="font-display text-4xl font-bold tracking-tight sm:text-5xl">Common questions</h2>
          <div className="mt-10 divide-y divide-ring rounded-3xl border border-ring bg-white">
            {faqs.map((f, i) => (
              <details key={f.q} className="group px-6 py-5" open={i === 0}>
                <summary className="flex min-h-11 cursor-pointer items-center justify-between gap-4 text-xl font-semibold">
                  {f.q}
                  <span aria-hidden className="text-3xl font-normal text-royal transition-transform group-open:rotate-45">
                    +
                  </span>
                </summary>
                <p className="mt-3 text-lg leading-relaxed text-muted">{f.a}</p>
              </details>
            ))}
          </div>
        </div>
      </section>

      {/* Guides */}
      <section id="guides" className="mx-auto max-w-6xl scroll-mt-16 px-4 py-20 sm:px-6 sm:py-28">
        <div className="flex flex-wrap items-end justify-between gap-4">
          <div>
            <h2 className="font-display text-4xl font-bold tracking-tight sm:text-5xl">Guides</h2>
            <p className="mt-3 max-w-2xl text-lg text-muted">Straight answers to what people ask before they hand over their clothes.</p>
          </div>
          <Link href="/blog" className="font-semibold text-royal underline-offset-4 hover:underline">
            All guides
          </Link>
        </div>
        <div className="mt-10">
          <GuideCards />
        </div>
      </section>
    </>
  );
}
