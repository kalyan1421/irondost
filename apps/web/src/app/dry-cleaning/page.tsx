import type { Metadata } from "next";
import { ServicePage } from "@/components/service-page";
import { priceCategory, priceNow } from "@/lib/prices";
import { site } from "@/lib/site";

const items = priceCategory("dry-cleaning").items;
const silkSaree = priceNow("dry-cleaning", "saree, silk");
const suit = priceNow("dry-cleaning", "suit (2");
const sherwani = priceNow("dry-cleaning", "sherwani");
const shirt = priceNow("dry-cleaning", "shirt");

const title = "Dry cleaning in LB Nagar: sarees, suits, sherwanis";
const description = `Dry cleaning picked up from your door around LB Nagar: silk saree ₹${silkSaree}, 2-piece suit ₹${suit}, sherwani ₹${sherwani}. Priced per piece, back in about 4 days.`;

export const metadata: Metadata = {
  title,
  description,
  alternates: { canonical: "/dry-cleaning" },
  openGraph: { title: `${title} | ${site.name}`, description },
};

export default function DryCleaningPage() {
  return (
    <ServicePage
      path="/dry-cleaning"
      name="Dry cleaning"
      serviceType="Dry cleaning"
      description={description}
      h1="Dry cleaning picked up from your door, priced per piece"
      kicker="Silk and pattu sarees · suits · sherwanis · lehengas · Around LB Nagar, Hyderabad"
      intro={`IronDost picks up your dry cleaning from your door around LB Nagar and brings it back in about 4 days, from ₹${shirt} a shirt, ₹${silkSaree} a silk saree and ₹${suit} a 2-piece suit. You see every price and the total in the app before you confirm, and pickup is free on orders of ₹200 or more.`}
      image={{ src: "hero-suit-cover", alt: "A dark suit in a clear protective cover, back from dry cleaning." }}
      covers={{
        heading: "What goes to dry cleaning",
        cards: [
          {
            name: "Sarees and ethnic wear",
            body: "Plain, silk, pattu and heavy-work sarees, lehengas, salwar suits, kurtas, sherwanis and dupattas. Tell us where the zari, embroidery or stones are.",
          },
          {
            name: "Suits and winter wear",
            body: "2 and 3-piece suits, blazers, waistcoats, sweaters, shawls, jackets (not leather), dresses and ties.",
          },
        ],
        after: {
          text: "Before you hand it over:",
          bullets: [
            "Point out every stain and say what caused it, if you know",
            "Show us zari, embroidery, beadwork and anything already loose",
            "Say if the colour has run before",
          ],
        },
      }}
      prices={{ heading: "Dry cleaning prices", items }}
      how={{
        heading: "How dry cleaning works",
        steps: [
          { title: "Book a pickup window", body: "Choose 7–11 am, 11 am–4 pm or 4–8 pm in the app, and enter your pieces by type." },
          { title: "Tell us about stains and delicate work", body: "Show the partner at the door, and add it to the care note in the app. A photo on WhatsApp helps." },
          { title: "Back in about 4 days", body: "Pressed and packed. Pay online, or in cash when it is delivered." },
        ],
      }}
      links={[
        { href: "/blog/wedding-wear-dry-cleaning-price-hyderabad", label: "Dry cleaning prices for wedding wear" },
        { href: "/blog/silk-saree-dry-cleaning-what-to-tell-us", label: "Silk saree dry cleaning: four things to tell us" },
        { href: "/blog/saree-ironing-roll-press-dry-cleaning-price", label: "Saree ironing, roll press or dry cleaning: which one?" },
        { href: "/blog/wash-and-iron-or-dry-clean-which-fabric", label: "Wash or dry clean? A fabric-by-fabric guide" },
      ]}
      faqs={[
        {
          q: "How long does dry cleaning take?",
          a: "About 4 days. For a wedding or a function, book at least a week ahead, and tell us the date when you book.",
        },
        {
          q: "Can every stain be removed?",
          a: "No. Some marks do not come out, especially old ones or ones that have been ironed over. We will try, and tell you honestly what is left.",
        },
        {
          q: "Is dry cleaning priced per piece?",
          a: "Yes. Every price is in the app and you see the total before you confirm. If we count a different number of pieces, the app shows the change and you approve it before work starts.",
        },
        {
          q: "Is pickup free?",
          a: "Yes, on orders of ₹200 or more. Orders below ₹200 pay a ₹30 pickup charge, and the app shows it before you confirm.",
        },
        {
          q: "Do you pick up in my area?",
          a: "We pick up within 6 km of LB Nagar Circle, in PIN codes 500074, 500060, 500035, 500068, 500070, 500079 and 500059. The app checks your address when you add it.",
        },
      ]}
      cta="Book a dry cleaning pickup"
    />
  );
}
