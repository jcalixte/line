# One image, not Docker Compose: Coolify's Compose build pack stops the stack
# before starting again, so only a single image gets a rolling update.

# Before the first FROM, or the FROM lines below cannot read it.
ARG GLEAM_IMAGE=ghcr.io/gleam-lang/gleam:v1.19.2-erlang-alpine
ARG ERLANG_IMAGE=erlang:29.2.0-alpine

# The gleam image is erlang:<OTP>-alpine plus /bin/gleam and lags OTP patch
# releases, so every Gleam stage and the runtime use ERLANG_IMAGE with gleam
# copied in.
FROM ${GLEAM_IMAGE} AS gleam-bin

FROM ${ERLANG_IMAGE} AS gleam
COPY --from=gleam-bin /bin/gleam /bin/gleam

# vue-tsc checks the Simulation's code, which imports the sim output.
FROM gleam AS sim
WORKDIR /build
COPY backend/ backend/
COPY sim/ sim/
RUN cd sim && gleam build

FROM node:22-alpine AS web
WORKDIR /app
COPY package.json pnpm-lock.yaml* ./
RUN corepack enable && pnpm install --frozen-lockfile
COPY . .
COPY --from=sim /build/sim/build/dev/javascript ./sim/build/dev/javascript
RUN pnpm build

FROM gleam AS api-deps
# sqlight builds the esqlite NIF from C, so the build stage needs a toolchain.
RUN apk add --no-cache build-base sqlite-dev
# Link the NIF to Alpine's libsqlite3 instead of compiling the bundled
# sqlite3.c amalgamation, which costs about a minute per build mode.
ENV ESQLITE_USE_SYSTEM=1
WORKDIR /build
# Download the dependencies and compile them against a stub module: this
# layer stays cached until gleam.toml or manifest.toml changes.
COPY backend/gleam.toml backend/manifest.toml ./
RUN mkdir src && echo 'pub fn main() { Nil }' > src/bluebin.gleam \
  && gleam build \
  && rm -rf src build/dev/erlang/bluebin

FROM api-deps AS api
COPY backend/ .
# test/wire_test.gleam reads ../src/wire.ts.
COPY src/wire.ts /src/wire.ts
ARG SKIP_TESTS=0
RUN if [ "$SKIP_TESTS" = "1" ]; then gleam build; else gleam test; fi
# `gleam export erlang-shipment` always recompiles every dependency from
# scratch, so ship the build above instead, laid out like a shipment
# (dev-only packages included).
RUN set -e; mkdir /shipment; cd build/dev/erlang; for ebin in */ebin; do \
      p=${ebin%/ebin}; mkdir /shipment/$p; cp -r $ebin /shipment/$p/; \
      if [ -d $p/priv ]; then cp -r $p/priv /shipment/$p/; fi; \
    done

# Same image for the runtime: the esqlite NIF is built against this OTP, this
# libc and this libsqlite3, so running it on a different base would fail to load.
FROM gleam
# ca-certificates: the server checks the TLS certificate of Nager.Date.
# apk upgrade: pick up Alpine security fixes newer than the base image.
RUN apk upgrade --no-cache && apk add --no-cache sqlite-libs ca-certificates
WORKDIR /app
COPY --from=api /shipment ./
COPY --from=web /app/dist ./static
# The SQLite file lives here: Coolify mounts the persistent volume on it.
RUN mkdir -p /app/data
EXPOSE 8000
ENV PORT=8000
# Two schedulers and two dirty IO threads, not one: wall screens hold Server-Sent Events streams,
# the Heijunka sequencer computes, and esqlite runs every SQLite call on a dirty IO thread, so one
# would queue every read behind a slow write. Otherwise sized like the idle apps (server ADR 0002).
ENV ERL_FLAGS="+S 2:2 +SDcpu 1:1 +SDio 2 +A 1 +sbwt none +sbwtdcpu none +sbwtdio none +Mea min"
# For a plain `docker run`; Coolify runs its own. 127.0.0.1: mist listens on
# IPv4 only, and busybox wget resolves localhost to ::1 first.
HEALTHCHECK --interval=15s --timeout=5s --start-period=20s --retries=3 \
  CMD wget -q -O /dev/null http://127.0.0.1:8000/api/health || exit 1
# What the entrypoint.sh of `gleam export erlang-shipment` runs.
ENTRYPOINT ["sh", "-c", "exec erl -pa /app/*/ebin -eval 'bluebin@@main:run(bluebin)' -noshell"]
