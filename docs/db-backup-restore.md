# Database backups and restores

The production database is the IronDost Supabase project's Postgres. Supabase keeps its own daily backups on paid
plans only, so this repository takes one of its own: `.github/workflows/db-backup.yml`.

| | |
| --- | --- |
| When | Every day at 02:30 IST, and on demand (Actions → Database backup → Run workflow) |
| What | `pg_dump` (Postgres 17 client, custom format, no owners or grants) of the whole database |
| Protection | Encrypted with `gpg --symmetric` (AES-256) using `BACKUP_PASSPHRASE` *before* it is written to disk |
| Check | The run decrypts the file again and lists it with `pg_restore --list`; it fails if there is no table data |
| Where | A workflow artifact named `irondost-db-<UTC date and time>.dump.gpg`, kept 30 days |
| Without secrets | The run logs a notice and does nothing (it does not fail) |

**Why encryption is not optional:** this repository is public, and any signed-in GitHub user can download the
artifacts of a public repository's runs. An unencrypted dump would publish every customer's name, phone number and
address. Never change the workflow to upload a plain dump, and never paste a dump into an issue or pull request.

## 1. Add the secrets (once)

GitHub → Settings → Secrets and variables → Actions → **New repository secret**:

| Secret | Value |
| --- | --- |
| `DATABASE_BACKUP_URL` | A Postgres connection string for the production database. Supabase → Connect → **Session pooler** (port 5432, works over IPv4). Better: a dedicated read-only role (below) instead of `postgres` |
| `BACKUP_PASSPHRASE` | A long random passphrase, e.g. `openssl rand -base64 32`. Store it in the password manager too: **without it no backup can ever be restored**, and GitHub will not show it again |

Optional read-only role (run once in the Supabase SQL editor, then use it in `DATABASE_BACKUP_URL`):

```sql
CREATE ROLE backup_reader LOGIN PASSWORD '<generate one>';
GRANT pg_read_all_data TO backup_reader;   -- Postgres 14+: read every table, write nothing
```

Then run the workflow by hand once and check the run summary says "N tables with data".

If you rotate `BACKUP_PASSPHRASE`, keep the old one until every artifact made with it has expired (30 days).

Note: GitHub turns off scheduled workflows in a public repository after 60 days without any commit. If the repo goes
quiet, re-enable "Database backup" under Actions.

## 2. Download and decrypt a backup

1. Actions → Database backup → pick a successful run → Artifacts → download. You get a zip with one `.dump.gpg` in it.
2. Unzip and decrypt (gpg asks for the passphrase):

   ```sh
   unzip irondost-db-*.zip
   gpg --decrypt --output irondost.dump irondost-db-*.dump.gpg
   ```

   Or with the GitHub CLI: `gh run download <run-id> --name <artifact-name>`.

3. Treat `irondost.dump` as customer data: keep it on your own machine, delete it when done (`rm irondost.dump`).

## 3. Restore into a throwaway database (never into production first)

You need Postgres 17 client tools (`brew install postgresql@17`) or Docker.

```sh
createdb irondost_restore_check
pg_restore --no-owner --no-privileges --dbname=postgresql://localhost:5432/irondost_restore_check irondost.dump
psql postgresql://localhost:5432/irondost_restore_check -c 'SELECT count(*) FROM orders;'
# when done
dropdb irondost_restore_check && rm irondost.dump
```

With Docker instead of local tools:

```sh
docker run --rm -d --name pg-restore -e POSTGRES_PASSWORD=x -p 55432:5432 postgres:17-alpine
sleep 5
docker exec -i pg-restore pg_restore -U postgres --no-owner --no-privileges -d postgres < irondost.dump
docker exec -it pg-restore psql -U postgres -c 'SELECT count(*) FROM orders;'
docker rm -f pg-restore
```

Some errors about Supabase-only schemas or extensions (`auth`, `storage`, `pgsodium`, `supabase_vault`) are expected
when restoring into plain Postgres; the app's tables live in `public`. To restore only the app: add `--schema=public`.

**Restoring production** (an incident, not a drill): take a fresh backup of the current state first, put the API into
maintenance (scale the Render service to 0 or suspend it), restore into a new Supabase project or a fresh database,
point `DATABASE_URL` on Render at it, start the API, check, and only then retire the old database. Decide this with
the owner; never `pg_restore --clean` over the live database.

## 4. Monthly restore drill (first working day of the month, about 20 minutes)

A backup that has never been restored is a hope, not a backup.

- [ ] The latest "Database backup" run succeeded, and so did every run in the last 7 days
- [ ] Download the latest artifact and decrypt it with the passphrase from the password manager
- [ ] Restore it into a throwaway database (section 3) with no errors in the `public` schema
- [ ] Row counts look right: `SELECT count(*) FROM users;`, `... FROM orders;`, and the newest order's `created_at` is from yesterday
- [ ] `_prisma_migrations` lists the same latest migration as `apps/api/prisma/migrations` on `main`
- [ ] Optional: point a local API at the restored database (`DATABASE_URL=... pnpm --filter @laundry/api dev`) and open `/v1/health`
- [ ] Drop the throwaway database and delete the decrypted dump
- [ ] Note the date, the artifact name and the result in the ops log

## 5. Rules for migrations

- **Take a fresh backup before deploying any migration.** Run "Database backup" by hand, wait for it to succeed, then
  merge. The API applies migrations when it starts (`prisma migrate deploy`), so the merge to `main` is the deploy.
- **Expand, then contract.** A migration must keep the version of the API that is currently running working:
  1. Expand: add the new column or table (nullable or with a default), and ship code that writes both old and new.
  2. Backfill the data.
  3. Switch reads to the new shape and ship.
  4. Contract, in a later release once nothing reads the old shape (and the mobile apps in the wild no longer need it):
     drop the old column or table.
  Never rename or drop a column in the same deploy that stops using it.
- CI fails a pull request whose migrations do not match `schema.prisma` (`pnpm --filter @laundry/api db:drift`).
