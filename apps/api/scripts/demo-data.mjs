// Fills a LOCAL development API with demo customers and orders by calling
// the API itself (so pricing, numbering and status rules all apply).
// Needs AUTH_DEV_BYPASS=true on the API and the seed's super admin.
//
//   pnpm --filter @laundry/api demo     (API must be running on API_URL)

const API = process.env.API_URL ?? 'http://localhost:4000';
const ADMIN = process.env.SEED_SUPER_ADMIN_PHONE?.replace(/^\+91/, '') ?? '9000000000';

async function call(phone, method, path, body) {
  const res = await fetch(`${API}/v1${path}`, {
    method,
    headers: { Authorization: `Bearer dev:${phone}`, 'content-type': 'application/json' },
    body: body ? JSON.stringify(body) : undefined,
  });
  const text = await res.text();
  const data = text ? JSON.parse(text) : null;
  if (!res.ok) throw new Error(`${method} ${path} → ${res.status} ${data?.code ?? ''} ${data?.message ?? ''}`);
  return data;
}

const istDate = (offsetDays) => {
  const d = new Date(Date.now() + 330 * 60_000 + offsetDays * 86_400_000);
  return d.toISOString().slice(0, 10);
};

const CUSTOMERS = [
  { phone: '9900000001', name: 'Priya Sharma', area: 'Banjara Hills', street: 'Road No. 12', lat: 17.4126, lng: 78.4482 },
  { phone: '9900000002', name: 'Arjun Mehta', area: 'Gachibowli', street: 'DLF Cyber City Road', lat: 17.4401, lng: 78.3489 },
  { phone: '9900000003', name: 'Lakshmi Iyer', area: 'Jubilee Hills', street: 'Road No. 36', lat: 17.4325, lng: 78.4071 },
  { phone: '9900000004', name: 'Farhan Ali', area: 'Kondapur', street: 'Botanical Garden Road', lat: 17.4615, lng: 78.3636 },
];

async function main() {
  await call(ADMIN, 'POST', '/auth/session', { app: 'ADMIN' });
  const catalog = await call(ADMIN, 'GET', '/catalog');
  const items = catalog.flatMap((c) => c.items);
  if (items.length < 3) throw new Error('Run the seed first (pnpm db:seed) so there is a catalogue');

  const orders = [];
  for (const [i, c] of CUSTOMERS.entries()) {
    await call(c.phone, 'POST', '/auth/session', { app: 'CUSTOMER' });
    await call(c.phone, 'PATCH', '/me', { name: c.name });
    let addresses = await call(c.phone, 'GET', '/me/addresses');
    if (addresses.length === 0) {
      await call(c.phone, 'POST', '/me/addresses', {
        houseNo: `Flat ${101 + i * 100}`,
        building: 'Sai Residency',
        street: c.street,
        area: c.area,
        city: 'Hyderabad',
        state: 'Telangana',
        pincode: '500034',
        latitude: c.lat,
        longitude: c.lng,
      });
      addresses = await call(c.phone, 'GET', '/me/addresses');
    }
    for (let n = 0; n < 2; n++) {
      const order = await call(c.phone, 'POST', '/orders', {
        items: [
          { catalogItemId: items[(i + n) % items.length].id, quantity: 3 + i },
          { catalogItemId: items[(i + n + 1) % items.length].id, quantity: 1 + n },
        ],
        pickupDate: istDate(1 + n),
        pickupSlot: ['MORNING', 'NOON', 'EVENING'][(i + n) % 3],
        deliveryDate: istDate(3 + n),
        deliverySlot: 'EVENING',
        pickupAddressId: addresses[0].id,
        paymentMethod: n === 0 ? 'COD' : 'ONLINE',
        instructions: n === 0 ? 'Please ring the bell twice' : undefined,
      });
      orders.push(order);
    }
  }

  // Move a few orders along so the board has something in every column.
  const [, b, c, d] = orders;
  await call(ADMIN, 'POST', `/admin/orders/${b.id}/status`, { status: 'PICKED_UP' });
  await call(ADMIN, 'POST', `/admin/orders/${b.id}/status`, { status: 'PROCESSING' });
  await call(ADMIN, 'POST', `/admin/orders/${c.id}/status`, { status: 'PICKED_UP' });
  await call(ADMIN, 'POST', `/admin/orders/${c.id}/status`, { status: 'PROCESSING' });
  await call(ADMIN, 'POST', `/admin/orders/${c.id}/status`, { status: 'READY_FOR_DELIVERY' });
  const out = await call(ADMIN, 'POST', `/admin/orders/${c.id}/status`, { status: 'OUT_FOR_DELIVERY' });
  await call(ADMIN, 'POST', `/admin/orders/${c.id}/status`, {
    status: 'DELIVERED',
    code: out.deliveryCode,
    collectedCash: true,
  });
  await call(CUSTOMERS[1].phone, 'POST', `/orders/${d.id}/cancel`, { reason: 'Travelling this week' });

  console.log(`Demo data ready: ${CUSTOMERS.length} customers, ${orders.length} orders.`);
}

main().catch((err) => {
  console.error(err.message);
  process.exitCode = 1;
});
