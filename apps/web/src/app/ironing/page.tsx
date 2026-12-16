import type { Metadata } from "next";
import { ServicePage } from "@/components/service-page";
import { priceCategory, priceNow } from "@/lib/prices";
import { site } from "@/lib/site";

const items = priceCategory("ironing").items;
const shirt = priceNow("ironing", "shirt");
const trousers = priceNow("ironing", "trousers");
const saree = priceNow("ironing", "saree");
const silk = priceNow("ironing", "silk");

const title = "Ironing service in LB Nagar: per piece, next day";
const description = `Doorstep ironing around LB Nagar: shirt ₹${shirt}, trousers ₹${trousers}, saree ₹${saree}, silk saree roll press ₹${silk}. Picked up from your door, back pressed the next day.`;

export const metadata: Metadata = {
  title,
  description,
  alternates: { canonical: "/ironing" },
  openGraph: { title: `${title} | ${site.name}`, description },
};

export default function IroningPage() {
  return (
    <ServicePage
      path="/ironing"
      name="Ironing"
      serviceType="Ironing service"
      description={description}
      h1="Ironing picked up from your door, back the next day"
      kicker="Shirts · trousers · kurtas · sarees · bedsheets · Around LB Nagar, Hyderabad"
      intro={`IronDost picks up your clean clothes from your door around LB Nagar, presses them and brings them back the next day, from ₹${shirt} a shirt and ₹${saree} a saree. You see every price and the total in the app before you confirm, and pickup is free on orders of ₹200 or more.`}
      image={{ src: "blazer-pressed", alt: "A freshly pressed blazer with sharp lapels, ready to wear." }}
      covers={{
        heading: "What ironing covers",
        cards: [
          {
            name: "Everyday ironing",
            body: "Clean, dry clothes that are only creased: shirts, T-shirts, trousers, jeans, kurtas, salwars, dupattas and bedsheets. Pressed, folded or hung, and packed.",
          },
          {
            name: "Saree roll press",
            body: `Silk and zari sarees are pressed on a roll press at a lower heat, so the border lies flat and the zari is not scorched. ₹${silk} a saree.`,
          },
        ],
        after: {
          text: "Ironing is for clothes that are already clean. If they have been worn, choose one of these instead:",
          bullets: [
            "Wash & Iron: washed in our own machines, then pressed",
            "Cotton saree wash, starch and roll press, under Wash & Iron",
            "Dry cleaning for silk, suits, and anything with heavy work",
          ],
        },
      }}
      prices={{ heading: "Ironing prices", items }}
      how={{
        heading: "How doorstep ironing works",
        steps: [
          { title: "Book a pickup window", body: "Choose 7–11 am, 11 am–4 pm or 4–8 pm in the app, and enter your pieces by type." },
          { title: "Hand over the bag", body: "Point out zari, embroidery or anything delicate, and add it to the care note in the app." },
          { title: "Back pressed the next day", body: "Pay online, or in cash when your clothes are delivered." },
        ],
      }}
      links={[
        { href: "/blog/ironing-price-per-piece-hyderabad", label: "Ironing price per piece: what a typical week costs" },
        { href: "/blog/saree-ironing-roll-press-dry-cleaning-price", label: "Saree ironing, roll press and dry cleaning prices" },
        { href: "/blog/how-doorstep-ironing-pickup-works", label: "How doorstep ironing pickup works, step by step" },
        { href: "/blog/ironing-for-pg-and-hostel-residents-dilsukhnagar", label: "Ironing for PG and hostel residents" },
      ]}
      faqs={[
        {
          q: "How long does ironing take?",
          a: "Ironing comes back the next day. If your order also has laundry or dry cleaning, the app offers delivery times that fit the slowest service.",
        },
        {
          q: "Is ironing charged per piece or by weight?",
          a: "Per piece. Every price is in the app and you see the total before you confirm. If we count a different number of pieces, the app shows the change and you approve it before work starts.",
        },
        {
          q: "Is pickup free?",
          a: "Yes, on orders of ₹200 or more. Orders below ₹200 pay a ₹30 pickup charge, and the app shows it before you confirm.",
        },
        {
          q: "Can you iron clothes I washed at home?",
          a: "Yes. That is what ironing is for: send clean, dry clothes and we press them.",
        },
        {
          q: "Do you pick up in my area?",
          a: "We pick up within 6 km of LB Nagar Circle, in PIN codes 500074, 500060, 500035, 500068, 500070, 500079 and 500059. The app checks your address when you add it.",
        },
      ]}
      cta="Book an ironing pickup"
    />
  );
}
