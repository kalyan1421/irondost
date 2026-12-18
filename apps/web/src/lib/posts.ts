/**
 * Blog posts. Plain data, rendered by `app/blog/[slug]/page.tsx`.
 *
 * Rules (from docs/marketing/blog-and-search-plan.md): answer first, one job per post, no competitor names,
 * no "best" or "cheapest", no invented customers or numbers. Prices are left out on purpose: they live in the app
 * and change; a wrong price on a page is worse than none. Update `updated` whenever a post changes.
 */

import { currentPrice, priceItem, priceNow as priceOf } from "@/lib/prices";

// priceItem / priceOf throw at build time when the rate card lacks the item, rather than quoting ₹0.
const shirtItem = priceItem("ironing", "shirt");
const shirtNow = currentPrice(shirtItem);
const shirtLine = shirtItem.offer ? `₹${shirtItem.offer} on the current offer (₹${shirtItem.price} regular)` : `₹${shirtNow}`;
const washShirtNow = priceOf("wash-and-iron", "shirt");
const suitNow = priceOf("dry-cleaning", "suit");
const p = priceOf;

export type PostSection = {
  heading: string;
  paragraphs?: string[];
  bullets?: string[];
  steps?: { title: string; body: string }[];
};

export type Post = {
  slug: string;
  title: string;
  /** Meta description: 150 to 160 characters, says what the reader gets. */
  description: string;
  published: string;
  updated: string;
  /** The opening paragraph. It answers the question in the title on its own. */
  answer: string;
  sections: PostSection[];
  faq?: { q: string; a: string }[];
  /** Slugs of the guides a reader of this one needs next, in order. */
  related: string[];
  /** Lead image under /redesign (stand-in photos until real ones are shot). Alt text says what it shows. */
  image: { src: string; alt: string };
};

/** Free pickup and drop from this order total; below it there is a ₹30 pickup charge. */
const freePickupFrom = 200;

// A week's bundle for the per-kg comparison: 7 shirts, 5 trousers, 2 towels.
const bundle = { shirts: 7, trousers: 5, towels: 2 };
const bundleFold =
  bundle.shirts * p("wash-and-fold", "shirt") + bundle.trousers * p("wash-and-fold", "trousers") + bundle.towels * p("wash-and-fold", "towel");
const bundleIron =
  bundle.shirts * p("wash-and-iron", "shirt") + bundle.trousers * p("wash-and-iron", "trousers") + bundle.towels * p("wash-and-iron", "towel");
/** Our stated guess at the bundle's dry weight, in kg. Said openly in the post as an assumption. */
const bundleKg = 5;
/** Per-kg rates seen on other Hyderabad services, November 2026 (02 Research). Not IronDost prices. */
const kgFold = { low: 65, high: 120 };
const kgFoldApps = { low: 75, high: 99 };
const kgIron = { low: 85, high: 160 };
const smallsCount = 20;
const smallsNow = smallsCount * p("wash-and-fold", "innerwear");
/** "₹50 less than", "₹90 more than" or "the same as": how `a` compares with `b`, so the wording follows the rate card. */
const vs = (a: number, b: number) => (a === b ? "the same as" : a < b ? `₹${b - a} less than` : `₹${a - b} more than`);

// School uniforms.
const uniformSet = p("wash-and-iron", "school uniform");
const uniformIronOnly = p("ironing", "shirt") + p("ironing", "trousers");
const uniformIronOnlyRegular = shirtItem.price + p("ironing", "trousers");

const areas =
  "LB Nagar, Dilsukhnagar, Chaitanyapuri, Saroornagar, Kothapet, HUDA Complex, Mansoorabad, Nagole, Bandlaguda, Vanasthalipuram, Karmanghat, Champapet, Santosh Nagar and Saidabad";

export const posts: Post[] = [
  {
    slug: "how-to-pack-your-laundry-bag-for-pickup",
    image: { src: "doorstep-handover", alt: "A cloth bag of clothes being handed over at an apartment door for an IronDost laundry pickup." },
    related: ["wash-and-iron-or-dry-clean-which-fabric", "will-laundry-bill-change-after-pickup", "how-doorstep-ironing-pickup-works"],
    title: "How to pack your laundry bag for pickup",
    description:
      "Empty the pockets, keep dry cleaning apart, set aside anything that may lose colour, and list your pieces by type. Five minutes before an IronDost laundry pickup.",
    published: "2026-11-20",
    updated: "2026-11-30",
    answer:
      "Empty every pocket, keep anything for dry cleaning in a separate bag, set aside new or dark clothes that may lose colour, and list your clothes by type in the app. Then show your partner any stains at the door. It takes about five minutes and helps your laundry come back the way you want it.",
    sections: [
      {
        heading: "1. Empty the pockets",
        paragraphs: [
          "Check every pocket for pens, cash, cards, keys, tissues and earphones. A pen or a tissue left in one shirt can mark or cover a whole load. Take off belts, brooches and anything that can be removed.",
        ],
      },
      {
        heading: "2. Keep each service apart",
        bullets: [
          "Laundry (wash and iron): everyday shirts, T-shirts, trousers, jeans and bedsheets.",
          "Ironing only: clean clothes that just need pressing.",
          "Dry cleaning: suits, blazers, silk sarees, and anything with zari, embroidery, beadwork or sequins.",
        ],
        paragraphs: ["One bag per service makes the handover at your door quick and stops a silk saree ending up with the laundry."],
      },
      {
        heading: "3. Set aside anything that may lose colour",
        paragraphs: [
          "New clothes and deep colours, especially reds, dark blues and new denim, can bleed in their first washes. Keep them on top of the bag and tell your partner, so we know to keep them apart from lighter clothes.",
        ],
      },
      {
        heading: "4. Point out stains",
        paragraphs: [
          "Show your partner each stain at the door and say what it is if you know: oil, curry, ink, mud. We will try to remove it, but we cannot promise it. Stains that have been washed and dried at home before are harder to shift.",
        ],
      },
      {
        heading: "5. Enter your pieces by type",
        paragraphs: [
          "In the app, add how many of each item you are sending: shirts, trousers, bedsheets. The bill is worked out from what you enter. If the workshop finds a different number of pieces, the app shows you the change and you approve it before work starts.",
        ],
      },
    ],
    faq: [
      {
        q: "Do I have to count exactly?",
        a: "Enter your best count. If the workshop finds a different number of pieces, the app shows you the change and you approve it before work starts. Nothing changes on your bill without you seeing it.",
      },
      {
        q: "Can I send towels or home clothes?",
        a: "Yes, as Wash & Fold: washed and folded, no ironing. It costs less than Wash & Iron, and every Wash & Fold price is on our rate card at irondost.in/prices.",
      },
    ],
  },
  {
    slug: "wash-and-iron-or-dry-clean-which-fabric",
    image: { src: "saree-zari", alt: "Hands folding a maroon silk saree with a gold zari border, the kind of piece that goes to dry cleaning." },
    related: ["how-to-pack-your-laundry-bag-for-pickup", "silk-saree-dry-cleaning-what-to-tell-us"],
    title: "Wash or dry clean? A fabric-by-fabric guide",
    description:
      "Cotton, denim and everyday synthetics usually go in the wash. Silk, wool suits and anything with zari or embroidery go to dry cleaning. Check the care label first.",
    published: "2026-11-20",
    updated: "2026-12-17",
    answer:
      "Everyday cotton, polycotton, denim and most synthetic clothes can be washed and ironed. Silk sarees, wool suits and blazers, and anything with zari, embroidery, beadwork or sequins should be dry-cleaned. The care label inside the garment is the first thing to check, and when it is missing or unclear, ask us before pickup.",
    sections: [
      {
        heading: "Read the care label",
        bullets: [
          "A tub of water: the garment can be washed. A number inside it is the highest water temperature in °C.",
          "A tub with a hand in it: hand wash only. Tell us when you hand it over.",
          "A crossed-out tub: do not wash.",
          "A circle: dry clean. \"Dry clean only\" in words means the same.",
        ],
      },
      {
        heading: "Usually wash and iron",
        bullets: [
          "Cotton and polycotton shirts and T-shirts",
          "Trousers and jeans",
          "Everyday cotton kurtas and salwars",
          "Bedsheets and pillow covers",
        ],
        paragraphs: [`Wash and iron is per piece, from ₹${washShirtNow} for a shirt, and you see every price in the app before you confirm.`],
      },
      {
        heading: "Usually dry cleaning",
        bullets: [
          "Suits, blazers and other tailored jackets",
          "Silk sarees and silk blouses",
          "Wool and wool-blend clothes",
          "Anything with zari, embroidery, beadwork, sequins or mirror work",
          "Lehengas and heavy occasion wear",
        ],
        paragraphs: [
          `Dry cleaning is priced higher than washing: a two-piece suit is ₹${suitNow}. The full list is on our prices page.`,
        ],
      },
      {
        heading: "Only needs pressing?",
        paragraphs: [
          "If a garment is already clean and just creased, choose ironing instead. It costs less than wash and iron, and it suits most clothes, including sarees. Tell us about zari or embroidery so it is pressed at a lower heat.",
        ],
      },
      {
        heading: "Not sure?",
        paragraphs: [
          "Send a photo of the garment and its label on WhatsApp before pickup, or ask your partner at the door. We would rather check first than put the wrong thing in a machine.",
        ],
      },
    ],
    faq: [
      {
        q: "Can a silk saree go in the wash?",
        a: "We send silk sarees to dry cleaning, not the machine. If it is clean and only creased, saree ironing is enough.",
      },
      {
        q: "What if there is no care label?",
        a: "Tell us what the fabric is if you know, or send a photo. If in doubt, dry cleaning is the safer choice for anything delicate or embellished.",
      },
    ],
  },
  {
    slug: "monsoon-laundry-why-clothes-wont-dry",
    image: { src: "finished-bed", alt: "Pressed shirts and folded clothes laid out on a bed, dry and ready to wear." },
    related: ["how-to-pack-your-laundry-bag-for-pickup", "wash-and-iron-or-dry-clean-which-fabric"],
    title: "Monsoon laundry: why clothes won't dry, and what we do",
    description:
      "In the monsoon, damp air and little airflow keep clothes wet for hours and leave a musty smell. Why it happens, what helps at home, and how IronDost handles laundry.",
    published: "2026-11-20",
    updated: "2026-11-20",
    answer:
      "Clothes dry when water in the fabric evaporates into the air. In the monsoon the air is already full of moisture, so evaporation is slow, and indoors there is little airflow to carry it away. Clothes that stay damp for hours start to smell musty. With IronDost, your laundry is washed in our own machines and the owner checks every load by hand before it is ironed, folded and packed.",
    sections: [
      {
        heading: "Why clothes stay wet",
        bullets: [
          "Humid air: when the air already holds a lot of moisture, it takes up water from wet clothes slowly.",
          "No sun and no breeze: clothes hung indoors or on a covered balcony get little moving air.",
          "Thick fabrics: jeans, towels and bedsheets hold more water and take the longest.",
          "Crowded racks: clothes touching each other trap damp air between them.",
        ],
      },
      {
        heading: "Why damp clothes smell",
        paragraphs: [
          "The musty smell comes from mould and bacteria that grow on fabric that stays damp too long. Once it sets in, it can come back each time the clothes get warm or a little damp again, so it is easier to prevent than to remove.",
        ],
      },
      {
        heading: "What helps at home",
        bullets: [
          "Run an extra spin so less water is left in the clothes.",
          "Space clothes out on the rack, with a gap between each piece.",
          "Use a fan, and keep a window open if the air outside is drier.",
          "Hang thick items like jeans and towels on their own, where the air moves most.",
          "Never fold or store clothes that still feel cool or damp.",
        ],
      },
      {
        heading: "What we do",
        paragraphs: [
          "Your laundry is washed in IronDost's own machines, not sent out. The owner checks every load by hand before it is ironed or folded, and nothing goes into a bag until it has passed that check.",
        ],
      },
    ],
    faq: [
      {
        q: "Does ironing help damp clothes?",
        a: "It drives out a little moisture, but ironing clothes that are still damp can set creases and trap the smell. Clothes should be dry before they are pressed.",
      },
    ],
  },
  {
    slug: "how-doorstep-ironing-pickup-works",
    image: { src: "doorstep-handover", alt: "A cloth bag of clothes being handed over at an apartment door for an IronDost pickup." },
    related: ["areas-we-serve-around-lb-nagar", "will-laundry-bill-change-after-pickup", "silk-saree-dry-cleaning-what-to-tell-us"],
    title: "How doorstep ironing pickup works in LB Nagar, step by step",
    description:
      "What happens after you book an IronDost pickup around LB Nagar: choosing items, the three pickup windows, the handover at your door, delivery and payment.",
    published: "2026-11-19",
    updated: "2026-11-30",
    answer:
      "You choose your clothes and a pickup window in the IronDost app, a partner collects them from your door, and they come back ready to wear: laundry in 2 days, dry cleaning in 4 days, ironing the next day. You see every price and the total before you confirm, and you can pay online or in cash at delivery.",
    sections: [
      {
        heading: "The five steps",
        steps: [
          {
            title: "Add your address",
            body: "The app checks whether your address is inside our area when you save it. We currently pick up within 6 km of LB Nagar Circle.",
          },
          {
            title: "Choose your items",
            body: "Pick ironing, wash and iron, or dry cleaning, and enter how many of each item you are sending. The app shows every price and the total before you confirm.",
          },
          {
            title: "Pick a window",
            body: "There are three pickup windows every day of the week: 7 am to 11 am, 11 am to 4 pm, and 4 pm to 8 pm. When a window is booked up the app shows it as Full, so pick the next one.",
          },
          {
            title: "Hand over at your door",
            body: "Hand the bag to your partner and point out any stains or delicate pieces. If the workshop finds a different number of pieces, the app shows you the change and you approve it before work starts.",
          },
          {
            title: "Back at your door",
            body: "Laundry comes back in 2 days, dry cleaning in 4 days, and ironing the next day; an order with more than one service follows the slowest. Pay online with UPI, a card or netbanking, or in cash when they arrive.",
          },
        ],
      },
      {
        heading: "Can I follow the order?",
        paragraphs: [
          "Yes. The order screen in the app shows each step from booking to delivery, and you get a notification when your clothes are picked up, being ironed, and on their way back. Your order number starts with ID; keep it handy if you call us.",
        ],
      },
      {
        heading: "Can I change or cancel?",
        paragraphs: [
          "You can cancel in the app until your clothes are picked up. After pickup, call or WhatsApp us and we will help. If you paid online and the order is cancelled, the money goes back to the method you paid with.",
        ],
      },
      {
        heading: "What should I tell you before pickup?",
        bullets: [
          "Any stain you want us to look at, and what caused it if you know.",
          "Delicate parts: zari, embroidery, beadwork, sequins.",
          "Anything that may lose colour.",
          "A photo on WhatsApp helps for anything unusual.",
        ],
      },
    ],
    faq: [
      {
        q: "Do I need the app to book?",
        a: "The app is the quickest way, because it shows prices and open windows. You can also call or WhatsApp us and we will book it for you.",
      },
      {
        q: "Do I have to be home for pickup?",
        a: "Someone needs to hand over the clothes. It can be anyone at home.",
      },
    ],
  },
  {
    slug: "areas-we-serve-around-lb-nagar",
    image: { src: "delivery-door", alt: "A suit in a clear cover and a bundle of pressed clothes handed back at a customer's door." },
    related: ["how-doorstep-ironing-pickup-works", "ironing-for-pg-and-hostel-residents-dilsukhnagar"],
    title: "Areas we serve around LB Nagar, with PIN codes",
    description:
      "IronDost picks up within 6 km of LB Nagar Circle, Hyderabad. See the 14 localities and 7 PIN codes we serve, and what to do if you live just outside.",
    published: "2026-11-19",
    updated: "2026-11-19",
    answer: `IronDost picks up and delivers within 6 km of LB Nagar Circle in Hyderabad, in seven PIN codes: 500074, 500060, 500035, 500068, 500070, 500079 and 500059. That covers ${areas}.`,
    sections: [
      {
        heading: "Localities by PIN code",
        bullets: [
          "500074: LB Nagar",
          "500060: Dilsukhnagar, Chaitanyapuri",
          "500035: Saroornagar, Kothapet, HUDA Complex",
          "500068: Mansoorabad, Nagole, Bandlaguda",
          "500070: Vanasthalipuram",
          "500079: Karmanghat, Champapet",
          "500059: Santosh Nagar, Saidabad",
        ],
      },
      {
        heading: "How do I know my address is covered?",
        paragraphs: [
          "Add your address in the app. It checks the distance from LB Nagar Circle and the PIN code together, and tells you straight away. Both have to match: an address in a listed PIN code but more than 6 km away is outside, and so is an address within 6 km in a PIN code we do not list.",
        ],
      },
      {
        heading: "I live just outside. Can you still come?",
        paragraphs: [
          "Not yet. Malakpet, Uppal and Balapur are just beyond the line today. You can still create an account and save your address; booking opens in more areas as we expand.",
        ],
      },
    ],
    faq: [
      {
        q: "Is there a pickup charge?",
        a: "Pickup and drop is free on orders of ₹200 or more. Below ₹200 there is a ₹30 pickup charge. The app shows every charge before you confirm the order. Nothing is added afterwards without your approval: if the workshop finds a different number of pieces, the app shows you the change and you approve it before work starts.",
      },
    ],
  },
  {
    slug: "silk-saree-dry-cleaning-what-to-tell-us",
    image: { src: "saree-zari", alt: "Hands folding a maroon silk saree with the gold zari border turned inside." },
    related: ["how-doorstep-ironing-pickup-works", "will-laundry-bill-change-after-pickup"],
    title: "Silk saree dry cleaning: four things to tell us before you hand it over",
    description:
      "Before giving a silk saree for dry cleaning, tell us about stains, zari and embroidery, colour that may run, and send a photo. It takes a minute.",
    published: "2026-11-19",
    updated: "2026-11-19",
    answer:
      "Before you hand over a silk saree, tell us four things: every stain and what caused it, where the zari, embroidery or beadwork is, whether the colour has run before, and send a photo of anything you are worried about. It takes a minute and it decides how the saree is handled.",
    sections: [
      {
        heading: "1. Show us every stain",
        paragraphs: [
          "Point to each mark and say what it is and how old it is, if you know: oil, turmeric, food, lipstick, mehndi. Older stains are harder. We will try to remove stains, but we cannot promise it, and we would rather tell you that before than after.",
        ],
      },
      {
        heading: "2. Point out the delicate parts",
        paragraphs: [
          "Zari borders, embroidery, beadwork and sequins need gentler handling and a lower iron. Tell us where they are, especially if the work is on the pallu only.",
        ],
      },
      {
        heading: "3. Say if the colour may run",
        paragraphs: [
          "New sarees and deep colours can bleed. If it has run before, tell us and we keep it apart from everything else.",
        ],
      },
      {
        heading: "4. Send a photo",
        paragraphs: [
          "A quick picture of the stain or the border on WhatsApp means nothing gets missed between your door and the table.",
        ],
      },
      {
        heading: "Ironing only?",
        paragraphs: [
          "If the saree is clean and only needs pressing, choose saree ironing instead of dry cleaning in the app. Tell us about zari and embroidery all the same.",
        ],
      },
    ],
    faq: [
      {
        q: "Can every stain be removed?",
        a: "No. Some marks do not come out, especially old ones or ones that have been ironed over. We will try and tell you honestly what is left.",
      },
      {
        q: "How long does dry cleaning take?",
        a: "Longer than ironing. Ask us when you book if you need it back for a wedding or function, and book early.",
      },
    ],
  },
  {
    slug: "ironing-for-pg-and-hostel-residents-dilsukhnagar",
    image: { src: "finished-bed", alt: "Pressed shirts and folded clothes laid out on a bed, ready for the week." },
    related: ["areas-we-serve-around-lb-nagar", "will-laundry-bill-change-after-pickup", "how-doorstep-ironing-pickup-works"],
    title: "Ironing for PG and hostel residents in Dilsukhnagar and LB Nagar",
    description:
      `No iron in your PG? IronDost irons shirts from ₹${shirtNow} a piece, picked up from PGs and hostels around Dilsukhnagar and LB Nagar, with free pickup and drop on orders of ₹200 or more.`,
    published: "2026-11-19",
    updated: "2026-11-19",
    answer:
      "If you live in a PG or hostel around Dilsukhnagar or LB Nagar, you can book ironing pickup from your door in the IronDost app, pay per piece, and get your clothes back pressed the next day. There is no minimum number of clothes. Pickup and drop is free on orders of ₹200 or more; below ₹200 there is a ₹30 pickup charge.",
    sections: [
      {
        heading: "Why it works for a PG",
        bullets: [
          `Shirt ironing is ${shirtLine} a piece, so five shirts come to ₹${shirtNow * 5}. Every price is shown before you confirm.`,
          "Pickup in the evening window, 4 pm to 8 pm, after college or work.",
          "Pay by UPI in the app or in cash at delivery.",
          "Your order and its status are in your own account, not in a shared notebook.",
        ],
      },
      {
        heading: "A week of shirts, sorted on Sunday",
        paragraphs: [
          "Most people book once a week: shirts and trousers for the coming week, picked up on Sunday evening and back on Monday. Add a kurta or a saree when there is an occasion.",
        ],
      },
      {
        heading: "Booking for the whole PG",
        paragraphs: [
          "Each person can book their own order from the same address. If you manage a PG and want one regular pickup for residents, call or WhatsApp us and we will work out a day that suits you.",
        ],
      },
      {
        heading: "Is my PG inside the area?",
        paragraphs: [
          "We pick up within 6 km of LB Nagar Circle, in PIN codes 500074, 500060, 500035, 500068, 500070, 500079 and 500059. The app checks your address when you add it.",
        ],
      },
    ],
  },
  {
    slug: "will-laundry-bill-change-after-pickup",
    image: { src: "screen-schedule", alt: "The IronDost app screen for choosing pickup and delivery times before confirming an order." },
    related: ["how-doorstep-ironing-pickup-works", "areas-we-serve-around-lb-nagar"],
    title: "Will the laundry bill change after pickup? What to check before you book",
    description:
      "With IronDost the price is fixed per piece and shown before you confirm. The total changes only if the number of pieces differs from what you entered, and then you see it first. Here is how it works.",
    published: "2026-11-19",
    updated: "2026-11-30",
    answer:
      "The total changes only if the number of pieces is different from what you entered. Prices are per piece and shown in the app before you confirm. If the workshop finds a different number of pieces, the app shows you the change and you approve it before work starts.",
    sections: [
      {
        heading: "Why bills change elsewhere",
        paragraphs: [
          "Bills usually change when the price was not clear at the start: a rate given by weight, a new total set at the shop without asking, or extra charges named only at delivery. All three leave you with a number you never agreed to.",
        ],
      },
      {
        heading: "How IronDost keeps the total fixed",
        steps: [
          { title: "Per-piece prices", body: "Every item has its price in the app. You see the total before you confirm." },
          {
            title: "You enter the pieces, you approve any change",
            body: "The bill is worked out from the items you enter in the app. If the workshop finds a different number of pieces, the app shows you the change and you approve it before work starts.",
          },
          { title: "Nothing is added later", body: "No charge appears at delivery that you did not see in the app." },
        ],
      },
      {
        heading: "What to check before you book",
        bullets: [
          "Count your clothes by type: shirts, trousers, sarees, bedsheets, and enter them in the app.",
          "Pick the right service for each item: ironing only, wash and iron, or dry cleaning.",
          "Check the total and the pickup window before you confirm.",
          "Keep anything you are unsure about aside and ask at pickup.",
        ],
      },
    ],
    faq: [
      {
        q: "What if a coupon applies?",
        a: "Apply it in the app before you confirm. The discounted total is what you pay, changed only if the number of pieces differs and you approve the new total.",
      },
      {
        q: "What if something is missing or damaged?",
        a: "Tell us within 48 hours of delivery with your order number, and we will sort it out.",
      },
    ],
  },
  {
    slug: "ironing-price-per-piece-hyderabad",
    image: { src: "finished-bed", alt: "Pressed shirts and folded clothes laid out on a bed after ironing." },
    related: ["how-doorstep-ironing-pickup-works", "ironing-for-pg-and-hostel-residents-dilsukhnagar", "will-laundry-bill-change-after-pickup"],
    title: "Ironing price per piece in Hyderabad (2026)",
    description: `Shirt ironing ₹${p("ironing", "shirt")}, trousers ₹${p("ironing", "trousers")}, saree ₹${p("ironing", "saree")}: IronDost's per-piece ironing prices around LB Nagar, what a typical week costs, and free pickup on ₹200+.`,
    published: "2026-12-17",
    updated: "2026-12-17",
    answer: `At IronDost, ironing is priced per piece: a shirt or T-shirt is ${shirtLine}, trousers or jeans ₹${p("ironing", "trousers")}, a kurta ₹${p("ironing", "kurta")} and a saree ₹${p("ironing", "saree")}. Pickup and drop are free on orders of ₹200 or more around LB Nagar, Hyderabad, and ironed clothes come back the next day.`,
    sections: [
      {
        heading: "Ironing prices at a glance",
        bullets: [
          `Shirt / T-shirt: ₹${p("ironing", "shirt")}`,
          `Trousers / jeans: ₹${p("ironing", "trousers")}`,
          `Kurta: ₹${p("ironing", "kurta")}`,
          `Pyjama / salwar: ₹${p("ironing", "pyjama")}`,
          `Dupatta: ₹${p("ironing", "dupatta")}`,
          `Saree: ₹${p("ironing", "saree")}`,
          `Silk / zari saree, roll press: ₹${p("ironing", "silk")}`,
          `Bedsheet: ₹${p("ironing", "bedsheet (single)")} single, ₹${p("ironing", "bedsheet (double)")} double`,
        ],
        paragraphs: ["These come from our rate card, which is the same one the app uses. The full list, with laundry and dry cleaning, is on the prices page."],
      },
      {
        heading: "Ironing only, or wash and iron?",
        paragraphs: [
          `Choose ironing only when the clothes are already clean and just creased. If they have been worn, choose wash and iron: a shirt is ₹${washShirtNow}, washed in our own machines and pressed. Mixing the two in one order is fine; each piece is priced by the service you pick.`,
        ],
      },
      {
        heading: "What a typical week costs",
        paragraphs: [
          `Five office shirts and three trousers come to ₹${5 * p("ironing", "shirt") + 3 * p("ironing", "trousers")} for ironing. Add two sarees and it is ₹${5 * p("ironing", "shirt") + 3 * p("ironing", "trousers") + 2 * p("ironing", "saree")}. Orders of ₹200 or more get free pickup and drop; below that there is a ₹30 pickup charge, so many people send a full week at once.`,
        ],
      },
      {
        heading: "What changes the price",
        bullets: [
          "The type of piece: a saree or a double bedsheet takes longer than a shirt.",
          "Silk and zari: these need a roll press and a lower heat, so they are priced separately.",
          "The count: you enter your pieces in the app. If we count a different number, the app shows the change and you approve it before work starts.",
        ],
      },
      {
        heading: "How pickup works",
        steps: [
          { title: "Book a window", body: "Pick 7–11 am, 11 am–4 pm or 4–8 pm in the app, or call or WhatsApp us." },
          { title: "Hand over the bag", body: "Our partner collects from your door anywhere within about 6 km of LB Nagar Circle." },
          { title: "Get it back pressed", body: "Ironing comes back the next day. Pay by UPI, card or cash at delivery." },
        ],
      },
    ],
    faq: [
      {
        q: "Is ironing charged per piece or per kg?",
        a: "Per piece. You see each piece's price and the total in the app before you confirm.",
      },
      {
        q: "Do you iron clothes I washed at home?",
        a: "Yes. That is what ironing only is for: send clean, dry clothes and we press them.",
      },
      {
        q: "Which areas do you pick up from?",
        a: `Homes, PGs and offices within about 6 km of LB Nagar Circle, including ${areas}.`,
      },
    ],
  },
  {
    slug: "saree-ironing-roll-press-dry-cleaning-price",
    image: { src: "saree-zari", alt: "A maroon silk saree with a gold zari border being folded by hand." },
    related: ["silk-saree-dry-cleaning-what-to-tell-us", "wash-and-iron-or-dry-clean-which-fabric", "ironing-price-per-piece-hyderabad"],
    title: "Saree ironing, roll press and dry cleaning prices",
    description: `Saree ironing ₹${p("ironing", "saree")}, silk roll press ₹${p("ironing", "silk")}, cotton starch ₹${p("wash-and-iron", "cotton saree")}, silk dry cleaning ₹${p("dry-cleaning", "saree, silk")}. Which one your saree needs, and how long it takes.`,
    published: "2026-12-17",
    updated: "2026-12-17",
    answer: `A clean saree that only needs pressing is ₹${p("ironing", "saree")} to iron, or ₹${p("ironing", "silk")} for a silk or zari saree on the roll press. A cotton saree washed, starched and roll pressed is ₹${p("wash-and-iron", "cotton saree")}. Dry cleaning is ₹${p("dry-cleaning", "saree, plain")} for a plain or cotton saree, ₹${p("dry-cleaning", "saree, silk")} for silk or pattu and ₹${p("dry-cleaning", "saree, heavy")} for heavy work.`,
    sections: [
      {
        heading: "Saree prices at a glance",
        bullets: [
          `Ironing, any saree: ₹${p("ironing", "saree")}`,
          `Silk / zari saree roll press: ₹${p("ironing", "silk")}`,
          `Cotton saree, wash, starch and roll press: ₹${p("wash-and-iron", "cotton saree")}`,
          `Dry cleaning, plain / cotton saree: ₹${p("dry-cleaning", "saree, plain")}`,
          `Dry cleaning, silk / pattu saree: ₹${p("dry-cleaning", "saree, silk")}`,
          `Dry cleaning, heavy work / designer saree: ₹${p("dry-cleaning", "saree, heavy")}`,
        ],
      },
      {
        heading: "Which service does your saree need?",
        bullets: [
          "Clean but creased: ironing. A roll press if it is silk or has zari, so the border lies flat.",
          "Worn cotton saree: wash, starch and roll press. It comes back crisp.",
          "Silk, pattu, or anything with heavy work that has been worn: dry cleaning. Water can dull silk and pull zari.",
          "Not sure: check the care label, or see our fabric guide.",
        ],
      },
      {
        heading: "How long each one takes",
        paragraphs: [
          "Ironing comes back the next day. Washed laundry, including the starched cotton saree, takes 2 days. Dry cleaning takes 4 days, so for a wedding or a function, book it at least a week ahead.",
        ],
      },
      {
        heading: "Before you hand it over",
        paragraphs: [
          "Point out stains, zari and embroidery, and say if the colour has run before. A photo on WhatsApp helps. Our silk saree guide lists the four things worth telling us.",
        ],
      },
    ],
    faq: [
      {
        q: "What is a roll press?",
        a: "A heated roller that presses the full length of the saree evenly. It suits silk and zari better than a hand iron.",
      },
    ],
  },
  {
    slug: "wedding-wear-dry-cleaning-price-hyderabad",
    image: { src: "hero-suit-cover", alt: "A dark suit in a clear protective cover, back from dry cleaning." },
    related: ["silk-saree-dry-cleaning-what-to-tell-us", "saree-ironing-roll-press-dry-cleaning-price", "wash-and-iron-or-dry-clean-which-fabric"],
    title: "Dry cleaning prices for wedding wear, Hyderabad",
    description: `Sherwani ₹${p("dry-cleaning", "sherwani")}, lehenga from ₹${p("dry-cleaning", "lehenga, plain")}, 2-piece suit ₹${suitNow}, silk saree ₹${p("dry-cleaning", "saree, silk")}. Per-piece dry cleaning prices and how many days to allow before the function.`,
    published: "2026-12-17",
    updated: "2026-12-17",
    answer: `At IronDost, dry cleaning a sherwani is ₹${p("dry-cleaning", "sherwani")}, a 2-piece suit ₹${suitNow}, a 3-piece suit ₹${p("dry-cleaning", "suit (3")}, a plain lehenga ₹${p("dry-cleaning", "lehenga, plain")} and a heavy-work lehenga ₹${p("dry-cleaning", "lehenga, heavy")}. Dry cleaning takes 4 days, so book at least a week before the function.`,
    sections: [
      {
        heading: "Wedding wear prices at a glance",
        bullets: [
          `Sherwani: ₹${p("dry-cleaning", "sherwani")}`,
          `Suit: ₹${suitNow} for 2 pieces, ₹${p("dry-cleaning", "suit (3")} for 3`,
          `Blazer / coat: ₹${p("dry-cleaning", "blazer")}`,
          `Waistcoat: ₹${p("dry-cleaning", "waistcoat")}`,
          `Kurta pyjama set: ₹${p("dry-cleaning", "kurta pyjama")}`,
          `Lehenga: ₹${p("dry-cleaning", "lehenga, plain")} plain, ₹${p("dry-cleaning", "lehenga, heavy")} heavy work`,
          `Saree: ₹${p("dry-cleaning", "saree, silk")} silk or pattu, ₹${p("dry-cleaning", "saree, heavy")} heavy work`,
          `Dress / gown: ₹${p("dry-cleaning", "dress")}`,
          `Dupatta: ₹${p("dry-cleaning", "dupatta")}`,
        ],
      },
      {
        heading: "How many days to allow",
        paragraphs: [
          "Dry cleaning takes 4 days from pickup. For a wedding, book at least a week ahead so there is time to check the piece and fix anything before the day. In the busy season, earlier is better.",
        ],
      },
      {
        heading: "Clean it after the function too",
        paragraphs: [
          "Food, sweat and mehndi set into silk and zari if the outfit goes into the cupboard as it is. Send it within a few days of the function, and point out every mark when you hand it over.",
        ],
      },
      {
        heading: "Heavy work, zari and stones",
        paragraphs: [
          "Tell us where the embroidery, stones or zari are, and if anything is already loose. We handle those parts gently, but we cannot promise that a loose stone survives cleaning, and we would rather say so before.",
        ],
      },
    ],
    faq: [
      {
        q: "Can you do it faster for a wedding?",
        a: "Ask us when you book. Standard dry cleaning is 4 days; tell us the date of the function and we will say honestly what is possible.",
      },
      {
        q: "Do you pick up wedding wear from home?",
        a: `Yes, from anywhere within about 6 km of LB Nagar Circle, including ${areas}. Pickup is free on orders of ₹200 or more.`,
      },
    ],
  },
  {
    slug: "blanket-quilt-cleaning-price-hyderabad",
    image: { src: "finished-bed", alt: "A made bed with clean folded bedding, ready for guests." },
    related: ["how-to-pack-your-laundry-bag-for-pickup", "wash-and-iron-or-dry-clean-which-fabric", "ironing-price-per-piece-hyderabad"],
    title: "Blanket and quilt cleaning price before Sankranti",
    description: `Blanket cleaning from ₹${p("home-and-bulky", "blanket (single)")}, quilt from ₹${p("home-and-bulky", "quilt / comforter (single)")}, curtains from ₹${p("home-and-bulky", "curtain (window")}. Per-piece prices, about 3 days, and the date to book by before Sankranti.`,
    published: "2026-12-17",
    updated: "2026-12-17",
    answer: `At IronDost, cleaning a single blanket is ₹${p("home-and-bulky", "blanket (single)")} and a double ₹${p("home-and-bulky", "blanket (double)")}; a quilt or comforter is ₹${p("home-and-bulky", "quilt / comforter (single)")} single and ₹${p("home-and-bulky", "quilt / comforter (double)")} double. Blankets and quilts take about 3 days, so for Bhogi and Sankranti book a pickup by Friday 8 January.`,
    sections: [
      {
        heading: "Blanket, quilt and curtain prices",
        bullets: [
          `Blanket: ₹${p("home-and-bulky", "blanket (single)")} single, ₹${p("home-and-bulky", "blanket (double)")} double`,
          `Quilt / comforter: ₹${p("home-and-bulky", "quilt / comforter (single)")} single, ₹${p("home-and-bulky", "quilt / comforter (double)")} double`,
          `Curtain: ₹${p("home-and-bulky", "curtain (window")} a window panel, ₹${p("home-and-bulky", "curtain (door")} a door panel`,
          `Sofa cover: ₹${p("home-and-bulky", "sofa cover")} a seat`,
          `Soft toy, medium: ₹${p("home-and-bulky", "soft toy")}`,
        ],
        paragraphs: ["These come from our rate card, the same one the app uses. Prices are per piece, not by weight."],
      },
      {
        heading: "When to book before Sankranti",
        paragraphs: [
          "Blankets and quilts take about 3 days. Book a pickup by Friday 8 January and they are back before Bhogi, with a day to spare. The app shows your exact delivery slot before you confirm, so you can check it fits.",
          "The week before the festival is when everyone cleans out cupboards and gets ready for guests, so pickup windows fill up. Booking a week or two earlier is easier.",
        ],
      },
      {
        heading: "Why send them out instead of washing at home",
        bullets: [
          "A double blanket or quilt is too big and heavy for most home machines, and it is hard to rinse fully.",
          "A thick quilt can take days to dry on a balcony in winter, and a damp one starts to smell.",
          "Ours are washed in our own machines and dried properly before they are folded and packed.",
        ],
      },
      {
        heading: "Before you hand them over",
        steps: [
          { title: "Check the label", body: "If it says dry clean only, or it is wool or silk, tell us when you book." },
          { title: "Point out stains", body: "Show the partner any stain and say what it is. We will try, but cannot promise every mark comes out." },
          { title: "Count by type in the app", body: "Enter single and double separately. If we count differently, the app shows the change and you approve it first." },
        ],
      },
    ],
    faq: [
      {
        q: "How long does blanket cleaning take?",
        a: "About 3 days. The app shows the delivery slot for your order before you confirm.",
      },
      {
        q: "Is pickup free for blankets?",
        a: "Yes, on orders of ₹200 or more, which one blanket already crosses. Pickup is from homes within about 6 km of LB Nagar Circle.",
      },
      {
        q: "Can I send blankets with my regular laundry?",
        a: "Yes. Add them to the same order. A mixed order comes back when its slowest piece is ready.",
      },
    ],
  },
  {
    slug: "laundry-per-kg-or-per-piece-which-is-cheaper",
    image: { src: "doorstep-handover", alt: "A tied cloth bag of laundry passed from one person to another at an apartment front door." },
    related: ["wash-and-fold-or-wash-and-iron", "will-laundry-bill-change-after-pickup", "ironing-price-per-piece-hyderabad"],
    title: "Laundry per kg or per piece: which is cheaper?",
    description:
      "Per kg suits big loads of light clothes; per piece suits shirts and anything pressed. A week's laundry priced both ways, with Hyderabad per-kg rates for 2026.",
    published: "2026-12-18",
    updated: "2026-12-18",
    answer: `Per kg is usually cheaper for a big load of small, light things you do not need pressed: socks, innerwear, kids' clothes, gym wear. Per piece is usually the better deal for shirts, trousers and anything you want pressed, and you know the total before pickup. At IronDost a week of ${bundle.shirts} shirts, ${bundle.trousers} trousers and ${bundle.towels} towels is ₹${bundleFold} for Wash & Fold, or ₹${bundleIron} for Wash & Iron.`,
    sections: [
      {
        heading: "What per kg and per piece mean",
        paragraphs: [
          "Per kg: the bag is weighed and you pay a rate for each kilo. You learn the total once the bag is on the scale.",
          "Per piece: every item has its own price. At IronDost the app shows each price and the total before you confirm. The amount changes only if the number of pieces at pickup is different from what you entered, and then you approve the new total first.",
        ],
      },
      {
        heading: "Per-kg laundry rates in Hyderabad",
        bullets: [
          `Wash & fold: about ₹${kgFold.low}–${kgFold.high} a kg`,
          `Wash & iron: about ₹${kgIron.low}–${kgIron.high} a kg`,
          `Local apps mostly lead with ₹${kgFoldApps.low}–${kgFoldApps.high} a kg for wash & fold`,
        ],
        paragraphs: [
          "We looked at other Hyderabad services in November 2026. Their rates differ from one to the next and change often, so read the figures below as a range, not a quote.",
        ],
      },
      {
        heading: "How many clothes make 1 kg?",
        paragraphs: [
          "A common washing-machine rule of thumb is that about 4 to 5 cotton shirts make 1 kg. It is approximate: jeans and towels weigh much more per piece, and T-shirts, socks and innerwear much less. Weigh a full bag on a bathroom scale once and you will know your own number.",
        ],
      },
      {
        heading: "A week's laundry, priced both ways",
        paragraphs: [
          `Take a week's bundle: ${bundle.shirts} shirts, ${bundle.trousers} trousers and ${bundle.towels} towels. At our per-piece prices it is ₹${bundleFold} for Wash & Fold (₹${p("wash-and-fold", "shirt")} a shirt, ₹${p("wash-and-fold", "trousers")} trousers, ₹${p("wash-and-fold", "towel")} a towel) or ₹${bundleIron} for Wash & Iron (₹${p("wash-and-iron", "shirt")} a shirt, ₹${p("wash-and-iron", "trousers")} trousers, ₹${p("wash-and-iron", "towel")} a towel).`,
          `Per kg needs a weight. We assume about ${bundleKg} kg for this bundle, dry: roughly 1.5 kg of shirts, 2.5 kg of trousers and 1 kg of towels. That is our estimate, not a measurement; jeans or thick bath towels push it up.`,
          `At ${bundleKg} kg, wash & fold at ₹${kgFold.low}–${kgFold.high} a kg comes to ₹${bundleKg * kgFold.low}–${bundleKg * kgFold.high}, or ₹${bundleKg * kgFoldApps.low}–${bundleKg * kgFoldApps.high} at the rates local apps lead with. Wash & iron at ₹${kgIron.low}–${kgIron.high} a kg comes to ₹${bundleKg * kgIron.low}–${bundleKg * kgIron.high}.`,
          `So, honestly: at the lowest per-kg rate we saw, wash & fold by weight is ${vs(bundleKg * kgFold.low, bundleFold)} our total, and wash & iron by weight is ${vs(bundleKg * kgIron.low, bundleIron)} ours. Further up the range, per kg costs more, and a heavier bag costs more again.`,
        ],
      },
      {
        heading: "When per kg wins",
        bullets: [
          `Lots of small, light pieces. ${smallsCount} pairs of socks and innerwear are ₹${smallsNow} with us at ₹${p("wash-and-fold", "innerwear")} each, and may weigh only about a kilo.`,
          "T-shirts, gym wear and kids' clothes that you do not need pressed.",
          "One big mixed load that you would rather not count piece by piece.",
        ],
      },
      {
        heading: "When per piece wins",
        bullets: [
          "Shirts, trousers and kurtas you want pressed. Many per-kg rates cover washing only, with ironing charged on top.",
          "Heavy pieces such as jeans and towels, which push the weight up.",
          "Small orders. Per-kg services often have a minimum weight, so a few pieces can be charged as if there were more.",
          "Knowing the total before pickup. Our app shows every price and the total before you confirm.",
        ],
      },
      {
        heading: "Before you book a per-kg service, ask",
        bullets: [
          "Is there a minimum weight per order?",
          "Is ironing included, or charged extra?",
          "Who weighs the bag, and do you see the weight before washing starts?",
          "Are pickup and delivery charged separately?",
        ],
      },
    ],
    faq: [
      {
        q: "Does IronDost charge per kg?",
        a: "No. Everything is priced per piece, and the full rate card is at irondost.in/prices. The app shows every price and the total before you confirm.",
      },
      {
        q: "How many clothes are in 1 kg?",
        a: "Roughly 4 to 5 cotton shirts, by a common washing-machine rule of thumb. Jeans and towels weigh more, socks and T-shirts less, so treat it as a rough guide.",
      },
      {
        q: "Can I mix Wash & Fold and Wash & Iron in one order?",
        a: "Yes. Pick the service for each piece in the app: fold the T-shirts and towels, press the office shirts. Both come back in about 2 days.",
      },
      {
        q: "Is pickup free?",
        a: `Pickup and drop are free on orders of ₹${freePickupFrom} or more; below that there is a ₹30 pickup charge. A week's bundle like the one above clears ₹${freePickupFrom} either way.`,
      },
    ],
  },
  {
    slug: "wash-and-fold-or-wash-and-iron",
    image: { src: "delivery-door", alt: "A suit on a hanger and a stack of folded shirts in a clear bag handed over at an apartment door." },
    related: ["wash-and-iron-or-dry-clean-which-fabric", "laundry-per-kg-or-per-piece-which-is-cheaper", "how-to-pack-your-laundry-bag-for-pickup"],
    title: "Wash & Fold or Wash & Iron: which to pick?",
    description: `Wash & Fold is washed, dried and folded, from ₹${p("wash-and-fold", "shirt")} a piece. Wash & Iron comes back pressed, from ₹${p("wash-and-iron", "shirt")}. Which clothes go where, and the prices side by side.`,
    published: "2026-12-18",
    updated: "2026-12-18",
    answer: `Pick Wash & Fold for clothes you wear without pressing: T-shirts, nightwear, gym wear and towels. They are washed, dried and folded, from ₹${p("wash-and-fold", "shirt")} a piece. Pick Wash & Iron for office shirts, trousers and kurtas: washed, dried and pressed, from ₹${p("wash-and-iron", "shirt")} a piece. You can mix both in one order.`,
    sections: [
      {
        heading: "What each service includes",
        bullets: [
          "Wash & Fold: everyday clothes washed in our own machines, dried and folded. No pressing.",
          "Wash & Iron: washed and dried the same way, then pressed and folded, ready to wear.",
          "Both come back in about 2 days.",
        ],
      },
      {
        heading: "Prices side by side",
        bullets: [
          `Shirt / T-shirt: ₹${p("wash-and-fold", "shirt")} Wash & Fold, ₹${p("wash-and-iron", "shirt")} Wash & Iron`,
          `Trousers / jeans: ₹${p("wash-and-fold", "trousers")} Wash & Fold, ₹${p("wash-and-iron", "trousers")} Wash & Iron`,
          `Kurta: ₹${p("wash-and-fold", "shirt")} Wash & Fold, ₹${p("wash-and-iron", "kurta")} Wash & Iron`,
          `Towel: ₹${p("wash-and-fold", "towel")} Wash & Fold, ₹${p("wash-and-iron", "towel")} Wash & Iron`,
          `Bedsheet, single: ₹${p("wash-and-fold", "bedsheet (single)")} Wash & Fold, ₹${p("wash-and-iron", "bedsheet (single)")} Wash & Iron`,
          `Bedsheet, double: ₹${p("wash-and-fold", "bedsheet (double)")} Wash & Fold, ₹${p("wash-and-iron", "bedsheet (double)")} Wash & Iron`,
        ],
        paragraphs: ["These come from our rate card, the same one the app uses. Every price, including dry cleaning and ironing only, is at irondost.in/prices."],
      },
      {
        heading: "Send these to Wash & Fold",
        bullets: [
          "T-shirts and casual tops",
          "Nightwear and shorts",
          "Gym and sports wear",
          "Towels",
          "Innerwear and socks",
        ],
        paragraphs: ["Pressing adds little to clothes that crease the moment you wear them, so there is no point paying for it."],
      },
      {
        heading: "Send these to Wash & Iron",
        bullets: ["Office and school shirts", "Formal trousers", "Kurtas", "Bedsheets, if you like them crisp"],
        paragraphs: ["These are the clothes you would iron at home anyway. Washed and pressed together, they come back ready to hang."],
      },
      {
        heading: "Mix both in one order",
        paragraphs: [
          `Most weekly orders are a mix. Choose the service for each piece in the app: the T-shirts and towels as Wash & Fold, the office shirts as Wash & Iron. The total shows before you confirm, and pickup is free once it reaches ₹${freePickupFrom}.`,
        ],
      },
      {
        heading: "Neither one?",
        bullets: [
          "Clean but creased: choose ironing only. It comes back the next day.",
          "Silk, wool, suits, or anything with zari or embroidery: these go to dry cleaning. Our fabric guide shows which is which.",
        ],
      },
    ],
    faq: [
      {
        q: "Is Wash & Fold cheaper than Wash & Iron?",
        a: `Yes, for every item. A shirt is ₹${p("wash-and-fold", "shirt")} folded and ₹${p("wash-and-iron", "shirt")} pressed; trousers are ₹${p("wash-and-fold", "trousers")} and ₹${p("wash-and-iron", "trousers")}.`,
      },
      {
        q: "How long does each take?",
        a: "Both come back in about 2 days. The app shows your delivery slot before you confirm.",
      },
      {
        q: "Where do kids' clothes go?",
        a: `Everyday kids' clothes, shorts and nightwear can go to Wash & Fold at ₹${p("wash-and-fold", "shorts")} a piece. School uniforms are better as Wash & Iron, at ₹${p("wash-and-iron", "school uniform")} a set.`,
      },
    ],
  },
  {
    slug: "school-uniform-washing-ironing-price-lb-nagar",
    image: { src: "finished-bed", alt: "A stack of pressed shirts on a bed, next to a folded maroon saree and a suit in a clear cover." },
    related: ["wash-and-fold-or-wash-and-iron", "ironing-price-per-piece-hyderabad", "how-to-pack-your-laundry-bag-for-pickup"],
    title: "School uniform wash and iron price, LB Nagar",
    description: `A school uniform set, shirt and trousers, is ₹${uniformSet} washed and ironed or ₹${uniformIronOnly} ironed only. What a week of uniforms costs, with pickup around LB Nagar, Hyderabad.`,
    published: "2026-12-18",
    updated: "2026-12-18",
    answer: `At IronDost, a school uniform set of shirt and trousers is ₹${uniformSet} washed and ironed, and ₹${uniformIronOnly} if it only needs ironing. Five sets for one child come to ₹${5 * uniformSet} a week for Wash & Iron, which gets free pickup, or ₹${5 * uniformIronOnly} for ironing only. We pick up from homes within about 6 km of LB Nagar Circle.`,
    sections: [
      {
        heading: "Uniform prices",
        bullets: [
          `Wash & Iron, school uniform set (shirt and trousers): ₹${uniformSet}`,
          `Ironing only, shirt: ${shirtLine}`,
          `Ironing only, trousers: ₹${p("ironing", "trousers")}`,
          shirtItem.offer
            ? `Ironing only, a full set: ₹${uniformIronOnly} with the shirt offer, ₹${uniformIronOnlyRegular} at the regular shirt price`
            : `Ironing only, a full set: ₹${uniformIronOnly}`,
        ],
        paragraphs: ["These come from our rate card, the same one the app uses. Every price is at irondost.in/prices."],
      },
      {
        heading: "What a week costs",
        bullets: [
          `Wash & Iron, 5 sets for one child: ₹${5 * uniformSet}. ${5 * uniformSet >= freePickupFrom ? `That is over ₹${freePickupFrom}, so pickup and drop are free.` : `That is under ₹${freePickupFrom}, so a ₹30 pickup charge applies.`}`,
          `Ironing only, 5 sets: ₹${5 * uniformIronOnly}. ${5 * uniformIronOnly >= freePickupFrom ? `That is over ₹${freePickupFrom}, so pickup and drop are free.` : `That is under ₹${freePickupFrom}, so a ₹30 pickup charge applies, unless you add other clothes to reach ₹${freePickupFrom}.`}`,
          `Two children, 10 sets ironed only: ₹${10 * uniformIronOnly}, with free pickup.`,
        ],
        paragraphs: [
          "Wash & Iron comes back in about 2 days and ironing only the next day, so a weekly routine works best with enough sets to cover the days the uniforms are away.",
        ],
      },
      {
        heading: "Before you hand them over",
        steps: [
          {
            title: "Label every piece",
            body: "Uniforms look the same from one family to the next. Write your child's name on the inside label with a fabric marker, or sew in a name tag.",
          },
          {
            title: "Keep whites apart",
            body: "Put white shirts in one bag and coloured trousers and skirts in another, and tell our partner at the door. It helps keep white shirts white.",
          },
          {
            title: "Point out ink and food stains",
            body: "Show the partner each stain and say what it is. We will try to remove it, but we cannot promise it, especially for ink.",
          },
          {
            title: "Empty the pockets",
            body: "Pens, coins and erasers in a pocket can mark a whole load.",
          },
        ],
      },
      {
        heading: "Ready for school after Sankranti",
        paragraphs: [
          "Schools reopen after the Sankranti holidays. Book a pickup in the 4–8 pm window, after school hours. Ironing only comes back the next day, so book it the evening before you need the uniforms; Wash & Iron takes about 2 days, so book it two evenings before. The app shows your delivery slot before you confirm, so you can check it arrives in time.",
        ],
      },
    ],
    faq: [
      {
        q: "Can uniforms go in the same order as the family's laundry?",
        a: "Yes. Add them to the same order and pick the service for each piece. Tell us about whites and anything that may lose colour so we keep them apart.",
      },
      {
        q: "Is there a discount on the first order?",
        a: `Yes. Use code FIRST50 for ₹50 off your first order of ₹${freePickupFrom} or more. Details are at irondost.in/get.`,
      },
      {
        q: "Can you remove ink stains from a school shirt?",
        a: "We will try, but we cannot promise it. Point the stain out at pickup and tell us if it has already been washed at home.",
      },
      {
        q: "How do I pay?",
        a: "By UPI, card or cash. The app shows the total before you confirm.",
      },
    ],
  },
];

export const getPost = (slug: string) => posts.find((p) => p.slug === slug);

export const formatDate = (iso: string) =>
  new Date(`${iso}T00:00:00+05:30`).toLocaleDateString("en-IN", { day: "numeric", month: "long", year: "numeric", timeZone: "Asia/Kolkata" });
