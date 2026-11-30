# IronDost: laundry and dry cleaning first, new delivery times and Express

Status: **approved 30 November 2026, being built.** The full rate card (61 items in 5 categories, each with its own picture made with Gemini) is in `apps/api/prisma/catalogue/2026-12-rate-card.json`. Express is built on branch `feat/laundry-express`.

**Added on the owner's request (same ~10% rule):** Wash & Iron: frock / skirt ₹35, school uniform set ₹60, cushion cover ₹20. Wash & Fold: innerwear / socks ₹10. Dry Cleaning: salwar set with dupatta (3 pc) ₹250, waistcoat ₹170. Ironing: pyjama / salwar ₹15, bedsheet (double) ₹35.

## Decisions (answered 30 Nov)
| Question | Answer |
|---|---|
| Standard delivery | Laundry (Wash & Iron, Wash & Fold): 2 days. Dry cleaning and Home & bulky: 4 days. Ironing: next day. A mixed basket follows its slowest service |
| Express charge | +50% of the bill, at least ₹30 |
| What can be Express | Laundry and ironing only. Dry cleaning and Home & bulky stay at 4 days |
| Price level | About 10% under the Hyderabad median (the rate card below) |
| Laundry pricing | Per piece, as today (decided 20 Nov). No per-kg pricing |
| Items counted at pickup | No (owner, 30 Nov). Nothing in the app, site or reels may say they are |

## What you asked for

1. **Delivery times:** standard orders come back in 2–4 days (we need at least 2 days to do the work), and the app shows that. **Express** brings an order back in 1 day.
2. **Laundry and dry cleaning lead,** not only ironing.
3. **Prices** checked against the laundry apps trending in Hyderabad and Bangalore, item by item, then a plan to load them into the app.

## Price research in one table
Full data with every source: `Akvega clients/IronDost/02 Research/2026-11-30 laundry and dry cleaning prices Hyderabad Bangalore.md` (6 Hyderabad and 3 Bangalore brands with published rate cards, checked 30 Nov).

- **Hyderabad is about 25% cheaper than Bangalore for dry cleaning,** so we price against Hyderabad.
- **Express is a paid extra at almost every brand:** +30% to +100%. The most common is **+50% for next day** (Fabrico, LaundryGo).
- **Standard delivery is usually 48 h.** LaundroKart takes 4–5 days, so a 2–4 day promise is normal.
- **Free pickup usually needs about ₹350.** Ours starts at ₹200, which is better than the market.

## Proposed IronDost rate card (per piece, as today)
Rule used: about **10% under the Hyderabad median**, in round numbers. ✏️ = changes a live price; 🆕 = new item. **You set the final numbers.** Each one has to cover what the work costs you, and for dry cleaning, what your dry-cleaning partner charges.

### 1 · Laundry: Wash & Iron (comes first in the app) · ready in 2 days
| Item | Now | Proposed | Market |
|---|---|---|---|
| Shirt / T-shirt | ₹35 | ₹35 | Bangalore per piece ₹39–45; Tumbledry Hyderabad ~₹50 |
| Trousers / Jeans | ₹40 | ₹40 | ₹40–50 |
| Kurta / Kurti | — | ₹40 🆕 | — |
| Pyjama / Salwar / Leggings | — | ₹35 🆕 | — |
| Shorts / Nightwear / Kids' wear | — | ₹25 🆕 | — |
| Towel | — | ₹35 🆕 | ₹50–56 |
| Bedsheet, single | — | ₹55 🆕 | ₹56–70 |
| Bedsheet, double | ₹70 | ₹80 ✏️ | ₹86–90 |
| Pillow cover | — | ₹15 🆕 | — |
| Cotton saree, wash + starch + roll press | — | ₹99 🆕 | roll press alone ₹70–79 |

### 2 · Laundry: Wash & Fold 🆕 (no ironing; cheaper) · ready in 2 days
| Item | Proposed | Market |
|---|---|---|
| Shirt / T-shirt / Kurta | ₹25 | ₹29–30 a piece |
| Trousers / Jeans / Pyjama | ₹30 | ₹30 |
| Shorts / Nightwear / Kids' wear | ₹20 | — |
| Towel | ₹25 | ₹36–40 |
| Bedsheet, single / double | ₹40 / ₹55 | ₹40–50 / ₹56–70 |
| Pillow cover | ₹10 | — |

### 3 · Dry Cleaning · ready in 4 days
| Item | Now | Proposed | Hyderabad median |
|---|---|---|---|
| Shirt / T-shirt | — | ₹90 🆕 | ₹99 |
| Trousers / Jeans | — | ₹100 🆕 | ₹102–109 |
| Kurta | — | ₹120 🆕 | ₹140 |
| Kurta pyjama set | — | ₹200 🆕 | ₹228 |
| Salwar suit set (2 pc) | — | ₹200 🆕 | ₹218 |
| Dupatta | — | ₹50 🆕 | ₹59 |
| Saree, plain / cotton | — | ₹200 🆕 | ₹219 |
| Saree, silk / pattu | ₹250 | ₹250 | ~₹274 |
| Saree, heavy work / designer | — | ₹330 🆕 | ₹349 |
| Lehenga, plain | — | ₹330 🆕 | ₹350 |
| Lehenga, heavy work | — | ₹600 🆕 | ₹609+ |
| Suit, 2 piece | ₹350 | ₹330 ✏️ | ₹349 |
| Suit, 3 piece | — | ₹430 🆕 | ₹469 |
| Blazer / Coat | ₹200 | ₹240 ✏️ | ₹265 |
| Sherwani | — | ₹270 🆕 | ₹275 |
| Sweater | — | ₹170 🆕 | ₹189 |
| Jacket (not leather) | — | ₹230 🆕 | ₹255 |
| Shawl | — | ₹160 🆕 | ₹144–229 |
| Dress / Gown | — | ₹220 🆕 | ₹249 |
| Tie | — | ₹40 🆕 | ₹34 |

### 4 · Home & bulky 🆕 (dry clean or machine wash, our choice) · ready in 4 days
| Item | Proposed | Hyderabad median |
|---|---|---|
| Blanket, single / double | ₹280 / ₹380 | ₹315 / ₹415 |
| Quilt / Comforter, single / double | ₹280 / ₹420 | ₹457 (double) |
| Curtain, window / door panel | ₹150 / ₹200 | ₹169 |
| Sofa cover, per seat | ₹80 | ₹99 (Lotus) |
| Soft toy, medium | ₹250 | ₹280 |

Shoes, carpets and leather are left out. Add them only if your partner does them.

### 5 · Ironing (stays, moves to the end of the list) · next day
Unchanged: shirt ₹20 (offer ₹15), trousers ₹15, kurta ₹20, saree ₹50, dupatta ₹10, bedsheet single ₹25. **New:** silk / zari saree roll press **₹100** 🆕 (market ₹119).


## What the app can already do (release 2.2, live on the API)

| Need | Already there? | What it takes |
|---|---|---|
| A different delivery time per service (laundry, dry cleaning, ironing) | **Yes.** Each category has its own turnaround in admin; the app shows only the delivery windows that fit the slowest service in the basket, and a line such as "Dry cleaning takes about 3 days" | Set the hours in admin. No code |
| A minimum for everything | **Yes.** Settings → minimum turnaround (now 20 h) | Set it in admin. No code |
| Prices per piece, offer prices, sort order | **Yes.** Admin → Catalogue | Load the new rate card (script below) |
| Price per kg | Partly. Items can have the unit `KG`, but the bill is per item count, and the pickup partner has no scale step | Not in this plan: per piece only (decided 20 Nov) |
| **Express** (1-day, extra charge) | **No** | New feature: API, admin, app (below) |

Today the live catalogue is: Ironing (6 items, first), Wash & Iron (3 items), Dry Cleaning (3 items), all with a 20-hour turnaround.

## Delivery times (no code; set in admin)
| Service | Earliest delivery after pickup | What the app shows |
|---|---|---|
| Laundry (Wash & Iron, Wash & Fold) | **48 h** (2 days) | "Laundry takes about 2 days" |
| Dry Cleaning, Home & bulky | **96 h** (4 days) | "Dry cleaning takes about 4 days" |
| Ironing | 24 h (next day) | "Ironing takes about 1 day" |
| A mixed basket | the slowest service in it | the app offers only delivery windows that fit |
| **Express** (new) | **24 h**, laundry and ironing only | "Express: back tomorrow · +50%" (hidden when the basket has dry cleaning) |

⚠️ **Old app versions.** Anyone still on 2.1 doesn't send the basket when asking for delivery windows. They get windows based on the business-wide minimum, and the server then refuses a window that is too soon for dry cleaning. Until most users are on 2.2, set the business-wide minimum to the **longest** time (96 h). The 2.2 app ignores it for each service, because every category has its own hours.

## Express: what gets built
| Where | Change |
|---|---|
| Database (one migration) | **Settings:** Express on/off, Express hours (24), Express charge % (50), smallest Express charge (₹30). **Category:** "Express allowed" (on for Wash & Iron, Wash & Fold, Ironing; off for Dry Cleaning, Home & bulky). **Order:** "is Express", "Express charge" |
| API | Delivery windows take `express=true` and use the Express hours. Placing an order takes `express`; the Express charge is added to the bill, and the bill, change and refund maths include it. The order and invoice show it. Public config tells the app whether Express is on, plus the % and hours. Moving an order keeps the Express hours |
| Admin | **Settings:** an Express card. **Catalogue:** an "Express allowed" switch per category. **Orders:** an EXPRESS badge, an Express filter on the list, the charge on the bill. **New order:** an Express switch |
| Customer app (release 2.3) | **Schedule:** an "Express · back tomorrow · +50%" switch that reloads the delivery windows. **Checkout and bill:** an "Express charge" line. **Order card and detail:** an Express badge. Telugu and English text, plus tests |
| Website | "Usually the next day" becomes "Laundry in 2 days, dry cleaning in 4, Express next day". The rate card is refreshed from the new catalogue (`apps/web/src/lib/prices.ts`). Remove "a partner … confirms the count with you" from the blog (`posts.ts`), because the team doesn't count items at pickup |

**Safe order of release:**
1. Ship the API and admin with Express **off**. Old apps never send `express`, so nothing changes for them.
2. Load the new rate card and the delivery hours.
3. Submit app 2.3 to both stores.
4. Turn Express **on** in admin once 2.3 is live.

## Dry Cleaning and Wash & Fold lead (owner, 30 Nov)
| Where | What changed | State |
|---|---|---|
| Price list order (live) | Wash & Fold 0, Dry Cleaning 1, Wash & Iron 2, Home & Bulky 3, Ironing 4. Booking opens on Wash & Fold | **Live 30 Nov** |
| App Home (release 2.3) | The two big tiles are **Wash & Fold** ("From ₹10", "Back in 2 days") and **Dry Cleaning** ("Shirt ₹90", "Sarees, suits, sherwanis"). Wash & Iron and Ironing sit under them; a wide "Blankets & curtains" tile opens Home & Bulky. The Carpets and Saree tiles are gone (no such services). New 3D art for Wash & Fold and Home & Bulky | Built, tests pass |
| App on 2.2 today | Home's big "Laundry" tile already opens Wash & Fold (it is now the first laundry category) and shows "₹25 a piece" | **Live 30 Nov** |
| Website home | Title "Dry Cleaning and Wash & Fold Pickup in LB Nagar"; the two lead the services as featured cards with from-prices; FAQ gives 2 / 4 / 1 day | Built, deploys with the site |
| Website rate card | Wash & Fold first, then Dry Cleaning; all 61 items | Built, deploys with the site |
| Store listing | Title "IronDost: Dry Cleaning & Laundry Pickup"; first screenshots = Home tiles, Dry Cleaning list, Wash & Fold list | With app 2.3 |
| Marketing | Next posters and reels lead with dry cleaning (sarees, suits, blankets) and Wash & Fold from ₹10 | Calendar update |

## How the new prices get into the app
1. The approved rate card is written as one file, `apps/api/prisma/catalogue-2026-12.json` (categories, items, prices, turnaround hours, sort order).
2. It is loaded into the local database. Then `scripts/push-catalogue.sh` does a **dry run** against production: it prints every ADD / DIFFERS / same line, and you check it.
3. With your OK it runs with `--apply --overwrite`. It adds the new categories and items and updates the changed prices. It never deletes anything; items being retired are switched off with "active = no".
4. Turnaround hours per category and the business-wide minimum are set in admin (or by the same file).
5. Checks: the public `/v1/catalog` shows the new list, a test order is priced right in admin, and the website rate card is rebuilt.

## Effort
| Piece | Time |
|---|---|
| Rate card + delivery hours (data only) | half a day, after your approval |
| Express in the API + admin, with tests | 2–3 days |
| Express in the app + release 2.3 | 2 days + store review (1–3 days) |
| Website and store copy | half a day |

## Marketing note
The reel rules (standard v4 §6) still say "never Express". When Express is live in the app, the facts list gets "Express: next day, +50%", plus the new delivery promise "laundry 2 days, dry cleaning 4 days".

