# Private photos

Customers' photos show their clothes, and sometimes their home: care-note photos (checkout), problem-report photos, and the
photos taken at pickup (by staff in admin, or by the pickup partner in the partner app). Until now they were stored in the
public bucket `irondost-uploads` with a year of caching, so anyone with a link could open them for ever.

With a private bucket set, the API stores those photos there and never hands out a permanent link:

- Each order or report response carries **signed links** for its photos, made for that response only: the customer who owns
  the order, the partner assigned to it, and staff. A link looks like
  `https://<api>/v1/photos/care/<user>/<photo>.webp?exp=...&sig=...` and works for 10 to 15 minutes.
- Opening a link sends the viewer on to a one-minute signed URL from Supabase. The image itself never passes through the API.
- A forged or changed link is refused (403), an old one says it has expired (410). The apps get fresh links each time they
  load the order again.
- Catalogue, promotion and banner images stay in the public bucket, as before.

Without the private bucket the API behaves exactly as before (public URLs), and logs a warning at start-up in production.

## 1. Create the private bucket (Supabase)

1. Supabase dashboard → the IronDost project → **Storage** → **New bucket**.
2. Name: `irondost-private`. **Public bucket: off.**
3. Optional but sensible: *Restrict file upload size* 2 MB, *Allowed MIME types* `image/webp` (the API only stores WebP).
4. Do **not** add any storage policy for this bucket. The API uses the service key, which needs none; with no policy, nobody
   else (the anon key, signed-in app users) can list or read it.

## 2. Turn it on (Render)

On the `irondost-api` service → **Environment**:

| Variable | Value | Notes |
| --- | --- | --- |
| `SUPABASE_PRIVATE_BUCKET` | `irondost-private` | The bucket from step 1. Leave unset to keep the old behaviour. |
| `API_PUBLIC_URL` | *(optional)* | The API's public address used in photo links. Defaults to `RENDER_EXTERNAL_URL`, which Render sets itself, so it is only needed behind a custom domain. |

Save; Render redeploys. Deploy the code first and set the variable after, or both together: either order is safe. From then
on, new photos go to the private bucket.

The links are signed with a key derived from `SUPABASE_SERVICE_ROLE_KEY`. Rotating that key ends every link handed out
(the apps simply load fresh ones).

## 3. Move the photos already in the public bucket

Old photos keep working after step 2: when a photo is not in the private bucket yet, its link falls back to the public URL.
They are still public, though, until they are moved. Move them once, by hand, when it suits you. Nothing does this
automatically.

1. List them. Supabase → **SQL editor**:

   ```sql
   select name from storage.objects
   where bucket_id = 'irondost-uploads'
     and (name like 'care/%' or name like 'issues/%' or name like 'intake/%')
   order by name;
   ```

   Export the result as CSV and keep only the `name` column in a file, one key per line (`keys.txt`).

2. Copy each one into the private bucket. On your own computer, with the project URL and the secret key from Supabase →
   Project Settings → API Keys (never commit or paste the key anywhere else):

   ```sh
   export SUPABASE_URL=https://<project-ref>.supabase.co
   export KEY=<secret service_role key>
   while read -r key; do
     curl -sf -X POST "$SUPABASE_URL/storage/v1/object/copy" \
       -H "apikey: $KEY" -H "Authorization: Bearer $KEY" -H 'Content-Type: application/json' \
       -d "{\"bucketId\":\"irondost-uploads\",\"sourceKey\":\"$key\",\"destinationBucket\":\"irondost-private\",\"destinationKey\":\"$key\"}" \
       >/dev/null && echo "copied $key" || echo "FAILED $key"
   done < keys.txt
   ```

3. Check a few in the apps (an old order with a care photo, an old report): the photo should still show, now from a link to
   the private bucket. In Supabase → Storage → `irondost-private` the same folders (`care/`, `issues/`, `intake/`) exist.

4. Delete the public copies, in batches (the delete call takes a list):

   ```sh
   jq -R . keys.txt | jq -s '{prefixes: .}' > delete.json
   curl -sf -X DELETE "$SUPABASE_URL/storage/v1/object/irondost-uploads" \
     -H "apikey: $KEY" -H "Authorization: Bearer $KEY" -H 'Content-Type: application/json' -d @delete.json
   ```

   Run step 1's query again: it should return nothing. Copies the CDN cached earlier can live on until their cache
   expires; Supabase purges its CDN on delete on paid plans.

Delete `keys.txt` and `delete.json` afterwards.

## Notes

- Report photos are kept on the report as plain storage URLs (`.../irondost-uploads/issues/...`). That is only an
  identifier: the API turns it into a signed link for each viewer, whichever bucket the file is in.
- Deleting an account deletes that customer's care, report and pickup photos from storage (both buckets), right after the
  account is erased. A storage failure there is logged, not retried.
- Local development (`STORAGE_DRIVER=local`) has no private area: photos are served from `/uploads` as before.
