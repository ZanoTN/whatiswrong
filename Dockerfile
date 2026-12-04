# syntax=docker/dockerfile:1
# check=error=true

# Production image. Build and run by hand:
#   docker build -t whatiswrong .
#   docker run -d -p 8085:3000 -v whatiswrong_secrets:/rails/secrets \
#     -e DB_HOST=... -e DB_NAME=... -e DB_USERNAME=... -e DB_PASSWORD=... whatiswrong
# Ready-made setups: docker_compose_configs/.
#
# For a containerized dev environment, see .devcontainer/.

# Make sure RUBY_VERSION matches the Ruby version in .ruby-version
ARG RUBY_VERSION=3.4.13
FROM docker.io/library/ruby:$RUBY_VERSION-slim AS base

WORKDIR /rails

# Runtime packages only: libpq5 for the pg gem, jemalloc, curl for the healthcheck.
RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y curl libjemalloc2 libpq5 && \
    ln -s /usr/lib/$(uname -m)-linux-gnu/libjemalloc.so.2 /usr/local/lib/libjemalloc.so && \
    rm -rf /var/lib/apt/lists /var/cache/apt/archives

# Production environment, jemalloc for lower memory usage and latency.
ENV RAILS_ENV="production" \
    BUNDLE_DEPLOYMENT="1" \
    BUNDLE_PATH="/usr/local/bundle" \
    BUNDLE_WITHOUT="development:test" \
    LD_PRELOAD="/usr/local/lib/libjemalloc.so"

# Throw-away build stage to reduce size of final image
FROM base AS build

# Packages needed to build gems (libpq-dev for pg, libyaml-dev for psych)
RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y build-essential git libpq-dev libyaml-dev pkg-config && \
    rm -rf /var/lib/apt/lists /var/cache/apt/archives

# Install application gems (separate layer: rebuilt only when the Gemfile changes)
COPY Gemfile Gemfile.lock vendor ./

RUN bundle install && \
    rm -rf ~/.bundle/ "${BUNDLE_PATH}"/ruby/*/cache "${BUNDLE_PATH}"/ruby/*/bundler/gems/*/.git && \
    # -j 1 disable parallel compilation to avoid a QEMU bug: https://github.com/rails/bootsnap/issues/495
    bundle exec bootsnap precompile -j 1 --gemfile

# Copy application code
COPY . .

# Precompile bootsnap code for faster boot times.
# -j 1 disable parallel compilation to avoid a QEMU bug: https://github.com/rails/bootsnap/issues/495
RUN bundle exec bootsnap precompile -j 1 app/ lib/

# Precompile assets without requiring a real secret key
RUN SECRET_KEY_BASE_DUMMY=1 ./bin/rails assets:precompile


# Final stage for app image
FROM base

LABEL org.opencontainers.image.title="WhatIsWrong" \
      org.opencontainers.image.description="Collects error messages from multiple applications in one place" \
      org.opencontainers.image.source="https://github.com/ZanoTN/whatiswrong" \
      org.opencontainers.image.licenses="GPL-3.0"

# Run and own only the runtime files as a non-root user for security
RUN groupadd --system --gid 1000 rails && \
    useradd rails --uid 1000 --gid 1000 --create-home --shell /bin/bash

# Copy built artifacts: gems, application
COPY --from=build "${BUNDLE_PATH}" "${BUNDLE_PATH}"
COPY --from=build /rails /rails

# Only the directories written at runtime belong to the app user; code stays read-only for it.
# secrets/ holds the generated SECRET_KEY_BASE (mount a volume there to keep sessions across updates).
RUN mkdir -p /rails/secrets /rails/log /rails/tmp /rails/storage && \
    chown -R rails:rails /rails/secrets /rails/log /rails/tmp /rails/storage && \
    chmod 700 /rails/secrets

# Version of the image, shown in the footer (set by the build workflow)
ARG IMAGE_VERSION
ENV IMAGE_VERSION=${IMAGE_VERSION} \
    PORT=3000

USER 1000:1000

VOLUME ["/rails/secrets"]

EXPOSE 3000

# /up returns 200 once the app has booted (start-period covers db:prepare on first boot)
HEALTHCHECK --interval=30s --timeout=5s --start-period=60s --retries=3 \
  CMD curl -fsS "http://localhost:${PORT}/up" > /dev/null || exit 1

# Prepare the database, then start Puma (with Solid Queue)
CMD ["./bin/docker-entrypoint"]
