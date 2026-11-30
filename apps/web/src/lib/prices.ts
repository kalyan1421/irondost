/**
 * The rate card, copied from the live catalogue (GET /v1/catalog on the production API) on 30 November 2026.
 * The app is the source of truth. When a price changes in the admin, update this file and `pricesUpdated` the same day.
 * Amounts are whole rupees. `offer` is the current offer price, shown with the regular price struck through.
 * Order is display order, as in the app: Wash & Iron, Wash & Fold, Dry Cleaning, Home & Bulky, Ironing.
 * Source data: apps/api/prisma/catalogue/2026-12-rate-card.json (approved 30 November 2026).
 */
export type PriceItem = { name: string; unit: string; price: number; offer: number | null };
export type PriceCategory = { name: string; slug: string; items: PriceItem[] };

export const pricesUpdated = "2026-11-30";

export const priceList: PriceCategory[] = [
  {
    "name": "Wash & Iron",
    "slug": "wash-and-iron",
    "items": [
      {
        "name": "Shirt / T-shirt",
        "unit": "PIECE",
        "price": 35,
        "offer": null
      },
      {
        "name": "Trousers / Jeans",
        "unit": "PIECE",
        "price": 40,
        "offer": null
      },
      {
        "name": "Kurta / Kurti",
        "unit": "PIECE",
        "price": 40,
        "offer": null
      },
      {
        "name": "Pyjama / Salwar / Leggings",
        "unit": "PIECE",
        "price": 35,
        "offer": null
      },
      {
        "name": "Shorts / Nightwear",
        "unit": "PIECE",
        "price": 25,
        "offer": null
      },
      {
        "name": "Kids' wear",
        "unit": "PIECE",
        "price": 25,
        "offer": null
      },
      {
        "name": "Frock / Skirt",
        "unit": "PIECE",
        "price": 35,
        "offer": null
      },
      {
        "name": "School uniform (shirt + trousers)",
        "unit": "SET",
        "price": 60,
        "offer": null
      },
      {
        "name": "Towel",
        "unit": "PIECE",
        "price": 35,
        "offer": null
      },
      {
        "name": "Bedsheet (single)",
        "unit": "PIECE",
        "price": 55,
        "offer": null
      },
      {
        "name": "Bedsheet (double)",
        "unit": "PIECE",
        "price": 80,
        "offer": null
      },
      {
        "name": "Pillow cover",
        "unit": "PIECE",
        "price": 15,
        "offer": null
      },
      {
        "name": "Cushion cover",
        "unit": "PIECE",
        "price": 20,
        "offer": null
      },
      {
        "name": "Cotton saree (wash, starch, roll press)",
        "unit": "PIECE",
        "price": 99,
        "offer": null
      }
    ]
  },
  {
    "name": "Wash & Fold",
    "slug": "wash-and-fold",
    "items": [
      {
        "name": "Shirt / T-shirt / Kurta",
        "unit": "PIECE",
        "price": 25,
        "offer": null
      },
      {
        "name": "Trousers / Jeans / Pyjama",
        "unit": "PIECE",
        "price": 30,
        "offer": null
      },
      {
        "name": "Shorts / Nightwear / Kids' wear",
        "unit": "PIECE",
        "price": 20,
        "offer": null
      },
      {
        "name": "Towel",
        "unit": "PIECE",
        "price": 25,
        "offer": null
      },
      {
        "name": "Bedsheet (single)",
        "unit": "PIECE",
        "price": 40,
        "offer": null
      },
      {
        "name": "Bedsheet (double)",
        "unit": "PIECE",
        "price": 55,
        "offer": null
      },
      {
        "name": "Pillow cover",
        "unit": "PIECE",
        "price": 10,
        "offer": null
      },
      {
        "name": "Innerwear / Socks",
        "unit": "PIECE",
        "price": 10,
        "offer": null
      }
    ]
  },
  {
    "name": "Dry Cleaning",
    "slug": "dry-cleaning",
    "items": [
      {
        "name": "Shirt / T-shirt",
        "unit": "PIECE",
        "price": 90,
        "offer": null
      },
      {
        "name": "Trousers / Jeans",
        "unit": "PIECE",
        "price": 100,
        "offer": null
      },
      {
        "name": "Kurta",
        "unit": "PIECE",
        "price": 120,
        "offer": null
      },
      {
        "name": "Kurta pyjama set",
        "unit": "SET",
        "price": 200,
        "offer": null
      },
      {
        "name": "Salwar suit set (2 pc)",
        "unit": "SET",
        "price": 200,
        "offer": null
      },
      {
        "name": "Salwar suit set with dupatta (3 pc)",
        "unit": "SET",
        "price": 250,
        "offer": null
      },
      {
        "name": "Dupatta",
        "unit": "PIECE",
        "price": 50,
        "offer": null
      },
      {
        "name": "Saree, plain / cotton",
        "unit": "PIECE",
        "price": 200,
        "offer": null
      },
      {
        "name": "Saree, silk / pattu",
        "unit": "PIECE",
        "price": 250,
        "offer": null
      },
      {
        "name": "Saree, heavy work / designer",
        "unit": "PIECE",
        "price": 330,
        "offer": null
      },
      {
        "name": "Lehenga, plain",
        "unit": "PIECE",
        "price": 330,
        "offer": null
      },
      {
        "name": "Lehenga, heavy work",
        "unit": "PIECE",
        "price": 600,
        "offer": null
      },
      {
        "name": "Suit (2 piece)",
        "unit": "SET",
        "price": 330,
        "offer": null
      },
      {
        "name": "Suit (3 piece)",
        "unit": "SET",
        "price": 430,
        "offer": null
      },
      {
        "name": "Blazer / Coat",
        "unit": "PIECE",
        "price": 240,
        "offer": null
      },
      {
        "name": "Waistcoat",
        "unit": "PIECE",
        "price": 170,
        "offer": null
      },
      {
        "name": "Sherwani",
        "unit": "PIECE",
        "price": 270,
        "offer": null
      },
      {
        "name": "Sweater",
        "unit": "PIECE",
        "price": 170,
        "offer": null
      },
      {
        "name": "Jacket (not leather)",
        "unit": "PIECE",
        "price": 230,
        "offer": null
      },
      {
        "name": "Shawl",
        "unit": "PIECE",
        "price": 160,
        "offer": null
      },
      {
        "name": "Dress / Gown",
        "unit": "PIECE",
        "price": 220,
        "offer": null
      },
      {
        "name": "Tie",
        "unit": "PIECE",
        "price": 40,
        "offer": null
      }
    ]
  },
  {
    "name": "Home & Bulky",
    "slug": "home-and-bulky",
    "items": [
      {
        "name": "Blanket (single)",
        "unit": "PIECE",
        "price": 280,
        "offer": null
      },
      {
        "name": "Blanket (double)",
        "unit": "PIECE",
        "price": 380,
        "offer": null
      },
      {
        "name": "Quilt / Comforter (single)",
        "unit": "PIECE",
        "price": 280,
        "offer": null
      },
      {
        "name": "Quilt / Comforter (double)",
        "unit": "PIECE",
        "price": 420,
        "offer": null
      },
      {
        "name": "Curtain (window panel)",
        "unit": "PIECE",
        "price": 150,
        "offer": null
      },
      {
        "name": "Curtain (door panel)",
        "unit": "PIECE",
        "price": 200,
        "offer": null
      },
      {
        "name": "Sofa cover (per seat)",
        "unit": "PIECE",
        "price": 80,
        "offer": null
      },
      {
        "name": "Soft toy (medium)",
        "unit": "PIECE",
        "price": 250,
        "offer": null
      }
    ]
  },
  {
    "name": "Ironing",
    "slug": "ironing",
    "items": [
      {
        "name": "Shirt / T-shirt",
        "unit": "PIECE",
        "price": 20,
        "offer": 15
      },
      {
        "name": "Trousers / Jeans",
        "unit": "PIECE",
        "price": 15,
        "offer": null
      },
      {
        "name": "Kurta",
        "unit": "PIECE",
        "price": 20,
        "offer": null
      },
      {
        "name": "Pyjama / Salwar",
        "unit": "PIECE",
        "price": 15,
        "offer": null
      },
      {
        "name": "Saree",
        "unit": "PIECE",
        "price": 50,
        "offer": null
      },
      {
        "name": "Silk / zari saree roll press",
        "unit": "PIECE",
        "price": 100,
        "offer": null
      },
      {
        "name": "Dupatta",
        "unit": "PIECE",
        "price": 10,
        "offer": null
      },
      {
        "name": "Bedsheet (single)",
        "unit": "PIECE",
        "price": 25,
        "offer": null
      },
      {
        "name": "Bedsheet (double)",
        "unit": "PIECE",
        "price": 35,
        "offer": null
      }
    ]
  }
];
