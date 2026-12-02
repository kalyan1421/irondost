# IronDost Partner: a web app for delivery partners

Status: **live 30 November 2026** at https://irondost-partner.web.app (PR #8). partner.irondost.in waits for one DNS record: `partner` CNAME `irondost-partner.web.app`. Dispatch mode is *Offers* until changed in admin Settings → Dispatch.

## Decisions (answered 30 Nov)
| Question | Answer |
|---|---|
| Where | **partner.irondost.in**, a separate site just for partners |
| How jobs reach a partner | **Three modes, chosen in admin Settings → Dispatch:** (1) *Offers*: online partners get a New job card and accept or reject; (2) *Staff assign*: staff pick the partner in admin; (3) *One partner*: every pickup and delivery goes straight to one chosen partner, no accepting needed. Staff can always assign or reassign by hand in every mode |
| Proof at handover | **Customer's 4-digit delivery code.** The partner types it in to mark Delivered |
| Received at workshop | **The partner** taps *Dropped at workshop* when they hand the bag in |

## The goal
- A delivery partner opens a website on their phone and signs in with their mobile number and a code.
- They see the pickups and deliveries given to them.
- They mark each one done: picked up, out for delivery, delivered (and cash collected).
- The owner and staff keep checking and moving orders in the admin (admin.irondost.in), as today. Every tap a partner makes shows up there, and in the customer's app, straight away.

Web only: no Play Store or App Store app. Partners can add it to their home screen, and it then opens like an app.

## What already exists (no work needed)
| Piece | State |
|---|---|
| Partner accounts | Admin → *Delivery partners*: add a name and mobile number, turn off when they leave. Shows who is online and their last location |
| Sign-in | The API already lets a partner's number sign in to a "partner" app with a phone code (Firebase). A number not added in admin is refused: "This number is not registered" |
| Partner API | `/v1/driver/…`: go online, send location, job offers (accept / reject), my tasks (active and history), one order, change items at pickup, **picked up**, **out for delivery**, **delivered** (with "cash collected") |
| Assigning | Admin → order → *Partners* card: assign or remove the pickup and delivery partner. Automatic offers to online partners also exist, with a timer |
| Live updates | The API pushes order changes and new offers over a live connection (Socket.IO), to admin, the customer and the partner |
| Customer messages | Picked up, out for delivery and delivered already send pushes to the customer |

**So the work is mostly one new website.** The server needs only small additions.

## What gets built

### 1 · Partner website (new: `apps/partner`, at partner.irondost.in)
Next.js like the admin, mobile-first, big buttons, English and Telugu, installable on the home screen.

| Screen | What the partner sees and does |
|---|---|
| **Sign in** | Mobile number → 6-digit code. Stays signed in on that phone |
| **Today** (home) | An online / offline switch. Then two lists, in time order: **Pickups** and **Deliveries**. Each card shows the order number, time window, area, number of items, and "Cash to collect ₹X" when money is due |
| **New job** (only in *Offers* mode) | A full-screen card with pickup or delivery, area and time, plus Accept and Reject and a countdown. A sound plays when it arrives |
| **Order** | Customer's name, **Call** (opens the dialer), address with **Directions** (opens Google Maps), landmark and the rider instructions, and the item list. One big button for the next step: **Picked up** → **Dropped at workshop** → (cleaning, staff) → **Out for delivery** → **Delivered**. Delivered asks for the customer's **4-digit code**, then "Cash collected ₹X?" when money is due |
| **Done** | Today's finished jobs and the **cash collected today**, to hand over at the shop |
| **Me** | Name, phone, sign out, and the shop's support number |

Rules the screens follow:
- **No counting at pickup** (owner, 30 Nov). The partner never has to count. The workshop checks the pieces in admin, and the customer approves any change in the app.
- A partner only ever sees orders assigned to them; the API already enforces this.
- Customer phone numbers and addresses show only on active jobs, not in history.
- While the page is open and the partner is online, it sends the location every 60 seconds. A web page can't send its location in the background or when the phone is locked; admin shows "Stale location" when that happens.

### 2 · Small API additions
| Addition | Why |
|---|---|
| `GET /v1/driver/summary?date=` (jobs done, cash collected) | The *Done* screen and the end-of-day cash handover |
| **Dispatch mode** in settings: `OFFERS`, `MANUAL` or `SINGLE_PARTNER` plus the chosen partner. In *One partner* mode a new order's pickup, and its delivery once it is ready, are assigned to that partner at once, with no offer | Your three ways of giving out jobs |
| `POST /v1/driver/orders/:id/at-workshop` (picked up → at the workshop), by the pickup partner | The partner marks *Dropped at workshop* |
| **Delivery code:** a random 4-digit code per order. It goes in the *Out for delivery* push ("Your code is 4821"), so even 2.2 apps get it, and it shows on the order screen in app 2.3. *Delivered* needs the right code; 5 wrong tries lock it, and staff can still mark delivered in admin with a reason | Proof of handover |
| Allow the partner site's address in CORS | So the new site can call the API |

### 3 · Admin additions
| Addition | Why |
|---|---|
| *Delivery partners* page: a "Partner app link" to copy and send on WhatsApp | Partners know where to sign in |
| Each partner's row: today's jobs and cash collected | The owner checks partners at a glance |
| *Orders*: filter by partner | See everything one partner has |
| Settings → *Dispatch*: Offers / Staff assign / One partner, and which partner | Switch modes without code |
| Order page: the delivery code, and "Mark delivered without code" with a reason | Help a customer who can't find the code |

### 4 · Hosting
partner.irondost.in on Vercel, the same way the admin is hosted, deployed from `main`. Firebase phone sign-in needs the new domain added under *Authorized domains*: a one-time step in the Firebase console.

## How an order flows with the partner app
| Step | Who | Where |
|---|---|---|
| Order placed | Customer | App |
| Pickup assigned | Depends on the mode: a partner accepts an offer, staff assign, or it goes straight to the one partner | Partner / Admin / automatic |
| **Picked up** | Partner | Partner |
| **Dropped at workshop** | Partner | Partner |
| Cleaning → ready | Staff | Admin |
| Delivery assigned | Same three modes | Partner / Admin / automatic |
| **Out for delivery** | Partner | Partner |
| **Delivered**: customer's 4-digit code, then cash collected | Partner | Partner |
| Cash handed over at the end of the day | Partner → owner | *Done* screen, admin partner row |

## Effort
| Piece | Time |
|---|---|
| Partner website (sign-in, Today, Order, Done, Me, Telugu, home-screen install) | 3–4 days |
| API additions (dispatch modes, workshop step, delivery code, summary) + tests | 1.5 days |
| Admin additions (dispatch setting, code override, partner rows) | 1 day |
| Customer app: delivery code on the order screen (goes into 2.3 before it is uploaded) | half a day |
| Hosting, Firebase domain, a test run with one real partner | half a day |

## What the owner needs to give
1. The partners' names and mobile numbers (added in admin).
3. One partner to try it for a day before everyone uses it.
