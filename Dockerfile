FROM alpine:3 as downloader


ARG TARGETOS
ARG TARGETARCH
ARG TARGETVARIANT
ARG TARGETVARIANT
ARG PB_VERSION

ENV BUILDX_ARCH="${TARGETOS:-linux}_${TARGETARCH:-amd64}${TARGETVARIANT}"

# Since v0.41 PocketBase releases live on ganigeorgiev.com (the GitHub repo is
# archived); this URL redirects to the release file. The zip is checked against
# the release's checksums.txt before it is used.
ARG PB_DOWNLOAD=https://ganigeorgiev.com/meta/pocketbase/pocketbase/download/v${PB_VERSION}
RUN wget ${PB_DOWNLOAD}/pocketbase_${PB_VERSION}_${BUILDX_ARCH}.zip ${PB_DOWNLOAD}/checksums.txt \
    && grep " pocketbase_${PB_VERSION}_${BUILDX_ARCH}.zip\$" checksums.txt | sha256sum -c - \
    && unzip pocketbase_${PB_VERSION}_${BUILDX_ARCH}.zip \
    && chmod +x /pocketbase

# --------

# Node 22+ is required: the vite-ssg build pulls in a jsdom dependency
# (@exodus/bytes) that is ESM-only and cannot be require()'d on Node 21.
FROM node:24 as vue-builder

WORKDIR /app/ui

# Install deps first, from the lockfile, so this layer is cached across builds
# that only touch source. npm ci is lockfile-exact and fails if package.json and
# package-lock.json drift, unlike npm i.
COPY package.json package-lock.json ./
RUN npm ci

COPY . .

RUN npm run build

# --------

FROM alpine:3
RUN apk update && apk upgrade && apk add ca-certificates && rm -rf /var/cache/apk/*

ARG NODE_ENV=production
ENV NODE_ENV=$NODE_ENV

COPY public/images /pb_public/images
COPY public/favicon.ico /pb_public/.
COPY pb/hooks /pb_hooks
COPY pb/migrations /pb_migrations
COPY src/mocks/mocks.json /.

EXPOSE 8090

COPY --from=downloader /pocketbase /usr/local/bin/pocketbase
COPY --from=vue-builder /app/ui/dist /pb_public

# Applies migrations, seeds fixtures when NODE_ENV=development, then serves.
# Note this passes --migrationsDir, which the previous bare `pocketbase serve`
# ENTRYPOINT did not: without it PocketBase looks for migrations next to the
# binary (/usr/local/bin/pb_migrations) and silently starts with no collections.
COPY pb/entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

ENTRYPOINT ["/entrypoint.sh"]