# syntax=docker/dockerfile:1
# =============================================================================
# Shopify / Multi-gateway Checker — Go API server
# Two-stage build: golang toolchain compiles, alpine carries the binary.
# Render builds this image directly; Heroku is no longer in the path.
# =============================================================================

FROM golang:1.27-alpine AS build

WORKDIR /src

# CGO off keeps the binary static — no libc dependency in the runtime stage.
ENV CGO_ENABLED=0 \
    GOOS=linux \
    GOTOOLCHAIN=local \
    GOFLAGS=-mod=readonly

# Dependencies first so the module layer caches across source edits.
COPY go.mod go.sum ./
RUN go mod download

COPY . .

RUN go build -trimpath -ldflags="-s -w" -o /out/shopify_checker .

# -----------------------------------------------------------------------------

FROM alpine:3.23

# ca-certificates is required: every outbound TLS call to the site list uses it.
RUN apk add --no-cache ca-certificates tzdata \
    && adduser -D -H -u 10001 app

WORKDIR /app

COPY --from=build /out/shopify_checker /app/shopify_checker
COPY sites.txt /app/sites.txt

USER app

# Render injects PORT; 8081 is the fallback baked into main.go.
ENV PORT=8081
EXPOSE 8081

ENTRYPOINT ["/app/shopify_checker"]
