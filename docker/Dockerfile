# Multi-stage build of listmonk from source.
# Build context: source/listmonk   (see scripts/build-push.sh)
#
#   1. frontend : Node builds the Vue admin UI + email-builder
#   2. backend  : Go compiles the binary and stuffbin embeds all static assets in it
#   3. runtime  : small Alpine image, same entrypoint/layout as upstream

ARG LISTMONK_VERSION=v6.2.0

# ---------- 1. frontend ----------
FROM node:22-alpine AS frontend
ARG LISTMONK_VERSION
ENV VUE_APP_VERSION=${LISTMONK_VERSION} \
    # Cypress (e2e test devDependency) would download a ~220MB browser binary we don't need
    CYPRESS_INSTALL_BINARY=0
WORKDIR /src
COPY . .
RUN cd frontend/email-builder \
 && yarn install --frozen-lockfile --network-timeout 600000 \
 && yarn build \
 && mkdir -p ../public/static/email-builder \
 && cp -r dist/* ../public/static/email-builder/
# postinstall copies altcha.umd.js into static/public/static
RUN cd frontend \
 && yarn install --frozen-lockfile --network-timeout 600000 \
 && yarn build

# ---------- 2. backend ----------
FROM golang:1.26-alpine AS backend
ARG LISTMONK_VERSION
WORKDIR /src
RUN go install github.com/knadh/stuffbin/stuffbin@v1.3.0
COPY go.mod go.sum ./
RUN go mod download
COPY . .
COPY --from=frontend /src/frontend/dist ./frontend/dist
COPY --from=frontend /src/static ./static
RUN CGO_ENABLED=0 go build -o listmonk \
      -ldflags="-s -w -X 'main.buildString=${LISTMONK_VERSION} (custom docker build)' -X 'main.versionString=${LISTMONK_VERSION}'" \
      ./cmd \
 && stuffbin -a stuff -in listmonk -out listmonk \
      config.toml.sample schema.sql queries:/queries permissions.json \
      static/public:/public static/email-templates \
      frontend/dist:/admin i18n:/i18n

# ---------- 3. runtime ----------
FROM alpine:3
ARG LISTMONK_VERSION
LABEL org.opencontainers.image.title="listmonk" \
      org.opencontainers.image.version="${LISTMONK_VERSION}" \
      org.opencontainers.image.source="https://github.com/knadh/listmonk" \
      org.opencontainers.image.description="listmonk built from source for the K8s DevOps project"
RUN apk --no-cache add ca-certificates tzdata shadow su-exec
WORKDIR /listmonk
COPY --from=backend /src/listmonk .
COPY config.toml.sample config.toml
COPY docker-entrypoint.sh /usr/local/bin/
RUN chmod +x /usr/local/bin/docker-entrypoint.sh
EXPOSE 9000
ENTRYPOINT ["docker-entrypoint.sh"]
CMD ["./listmonk"]
