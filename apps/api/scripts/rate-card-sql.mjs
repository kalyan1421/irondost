#!/usr/bin/env node
// Turns a rate card (prisma/catalogue/<name>.json + images.json) into one SQL transaction that brings the catalogue in
// line with it. Run it from apps/api:
//
//   node scripts/rate-card-sql.mjs prisma/catalogue/2026-12-rate-card.json > /tmp/rate-card.sql          # apply
//   node scripts/rate-card-sql.mjs prisma/catalogue/2026-12-rate-card.json --plan > /tmp/plan.sql        # dry run
//
// Then run the file against the target with psql or `supabase db query --file`. The apply script is idempotent:
// categories match on slug, items on category and name ("was" renames an existing item first). Items of these
// categories that are not in the card are switched off, never deleted, because old orders point at them.
// The --plan script changes nothing and lists every category and item as ADD, CHANGE or same.
import { readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';

const [file, flag] = process.argv.slice(2);
if (!file) {
  console.error('usage: rate-card-sql.mjs <rate-card.json> [--plan]');
  process.exit(2);
}
const card = JSON.parse(readFileSync(file, 'utf8'));
const images = JSON.parse(readFileSync(join(dirname(file), 'images.json'), 'utf8'));

const q = (s) => (s === null || s === undefined ? 'null' : `'${String(s).replaceAll("'", "''")}'`);
const paise = (rupees) => (rupees === undefined || rupees === null ? 'null' : String(Math.round(rupees * 100)));
const cat = (slug) => `(select id from catalog_categories where slug = ${q(slug)})`;

for (const c of card.categories) {
  for (const i of c.items) {
    if (!images[i.image] && flag !== '--plan') throw new Error(`No image URL for "${i.image}" (${c.slug} / ${i.name})`);
    if (i.offer !== undefined && i.offer >= i.price) throw new Error(`Offer must be below price: ${c.slug} / ${i.name}`);
  }
  const names = c.items.map((i) => i.name);
  if (new Set(names).size !== names.length) throw new Error(`Duplicate item name in ${c.slug}`);
}

const out = [];
if (flag === '--plan') {
  const rows = card.categories.flatMap((c) =>
    c.items.map((i, n) => `(${q(c.slug)}, ${q(i.name)}, ${q(i.was ?? null)}, ${paise(i.price)}, ${paise(i.offer)}, ${n})`),
  );
  out.push(`with card(slug, name, was, price, offer, sort) as (values ${rows.join(',\n  ')})
select card.slug, card.name,
       coalesce(i.price_paise, w.price_paise) / 100 as live_rupees, card.price / 100 as new_rupees,
       case when i.id is null and w.id is null then 'ADD'
            when w.id is not null and i.id is null then 'RENAME from ' || card.was
            when (i.price_paise, i.offer_price_paise, i.sort_order, i.is_active) is distinct from (card.price, card.offer, card.sort, true) then 'CHANGE'
            else 'same' end as plan
from card
left join catalog_categories c on c.slug = card.slug
left join catalog_items i on i.category_id = c.id and i.name = card.name
left join catalog_items w on w.category_id = c.id and w.name = card.was
order by card.slug, card.sort;`);
  out.push(`select c.slug, i.name, 'SWITCH OFF' as plan from catalog_items i join catalog_categories c on c.id = i.category_id
where i.is_active and c.slug in (${card.categories.map((c) => q(c.slug)).join(', ')})
  and (c.slug, i.name) not in (${card.categories.flatMap((c) => c.items.flatMap((i) => [i.name, i.was].filter(Boolean).map((n) => `(${q(c.slug)}, ${q(n)})`))).join(', ')});`);
  console.log(out.join('\n\n'));
  process.exit(0);
}

out.push('begin;');
for (const c of card.categories) {
  out.push(`insert into catalog_categories (id, name, slug, sort_order, is_active, turnaround_hours, created_at, updated_at)
values (gen_random_uuid(), ${q(c.name)}, ${q(c.slug)}, ${c.sortOrder}, true, ${c.turnaroundHours ?? 'null'}, now(), now())
on conflict (slug) do update set name = excluded.name, sort_order = excluded.sort_order, is_active = true,
  turnaround_hours = excluded.turnaround_hours, updated_at = now();`);
  c.items.forEach((i, n) => {
    const where = `category_id = ${cat(c.slug)} and name = ${q(i.name)}`;
    if (i.was) {
      out.push(`update catalog_items set name = ${q(i.name)}, updated_at = now()
where category_id = ${cat(c.slug)} and name = ${q(i.was)}
  and not exists (select 1 from catalog_items where ${where});`);
    }
    const fields = `price_paise = ${paise(i.price)}, offer_price_paise = ${paise(i.offer)}, unit = ${q(i.unit ?? 'PIECE')}::"ItemUnit",
  image_url = ${q(images[i.image])}, sort_order = ${n}, is_active = true, updated_at = now()`;
    out.push(`update catalog_items set ${fields} where ${where};`);
    out.push(`insert into catalog_items (id, category_id, name, unit, price_paise, offer_price_paise, image_url, sort_order, is_active, created_at, updated_at)
select gen_random_uuid(), ${cat(c.slug)}, ${q(i.name)}, ${q(i.unit ?? 'PIECE')}::"ItemUnit", ${paise(i.price)}, ${paise(i.offer)}, ${q(images[i.image])}, ${n}, true, now(), now()
where not exists (select 1 from catalog_items where ${where});`);
  });
  out.push(`update catalog_items set is_active = false, updated_at = now()
where category_id = ${cat(c.slug)} and is_active and name not in (${c.items.map((i) => q(i.name)).join(', ')});`);
}
if (card.businessMinTurnaroundHours) {
  out.push(`update business_settings set min_turnaround_hours = ${card.businessMinTurnaroundHours}, updated_at = now() where id = 1;`);
}
out.push('commit;');
console.log(out.join('\n'));
