# Build from the repo root:  docker build -f apps/api/Dockerfile -t laundry-api .
# Node is pinned to the same minor as .nvmrc (24.21.x); the tag still picks up patch releases. Bump both together.
FROM node:24.21-alpine AS build
RUN corepack enable
WORKDIR /repo
COPY pnpm-lock.yaml pnpm-workspace.yaml package.json ./
# pnpm-workspace.yaml pins `useNodeVersion` for local development. In the image Node comes from the base image, and pnpm cannot
# download its own Node on Alpine (musl), so the build broke as soon as the node:24-alpine tag (used before) moved past the pinned version.
RUN sed -i '/^useNodeVersion:/d' pnpm-workspace.yaml
COPY apps/api/package.json apps/api/
RUN pnpm install --frozen-lockfile --filter @laundry/api --ignore-scripts
COPY apps/api apps/api
# `prisma generate` reads prisma.config.ts, which requires DATABASE_URL to exist, but it never connects. This placeholder
# lives only in the build stage; the runtime image below does not inherit it, and the real URL comes from the service settings.
ENV DATABASE_URL=postgresql://build:build@localhost:5432/build
RUN pnpm --filter @laundry/api build \
 && pnpm --filter @laundry/api deploy --prod --legacy /out \
 && cp -r apps/api/dist apps/api/prisma apps/api/prisma.config.ts /out/

FROM node:24.21-alpine
ENV NODE_ENV=production
WORKDIR /app
COPY --from=build /out .
USER node
EXPOSE 4000
# Apply pending migrations, then start. Prisma takes a lock, so several instances can start at once.
CMD ["sh", "-c", "node_modules/.bin/prisma migrate deploy && node dist/main.js"]
