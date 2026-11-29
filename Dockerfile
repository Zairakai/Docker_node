# BUILD ARGUMENTS - VERSIONS
# ================

# Build metadata
ARG IMAGE_VERSION=unknown
ARG GIT_COMMIT=unknown
ARG BUILD_DATE=unknown

# Minor line of the base image: the patch follows upstream, the tag of the release says which one
ARG NODE_VERSION=24.22

# STAGE 0: BASE
# ================
FROM node:${NODE_VERSION}-alpine AS base

LABEL maintainer="Stanislas Poisson <stanislas.p@the-white-rabbits.fr>" \
  org.opencontainers.image.source="https://gitlab.com/zairakai/dockers/node" \
  org.opencontainers.image.licenses="MIT" \
  org.opencontainers.image.description="Node.js 24 Alpine base image"

ARG IMAGE_VERSION
ARG GIT_COMMIT
ARG BUILD_DATE

ENV BUILD_STAGE=base \
  IMAGE_VERSION=${IMAGE_VERSION} \
  GIT_COMMIT=${GIT_COMMIT} \
  BUILD_DATE=${BUILD_DATE} \
  NODE_ENV=production \
  NPM_CONFIG_CACHE=/tmp/.npm \
  NPM_CONFIG_LOGLEVEL=warn \
  NODE_OPTIONS="--max-old-space-size=512"

EXPOSE 3000

RUN apk add --no-cache \
  bash=5.3.9-r1 \
  ca-certificates=20261020-r0 \
  tzdata=2026f-r0 \
  dumb-init=1.2.5-r4 \
  && mkdir -p /app /tmp/.npm \
  && chown -R node:node /app /tmp/.npm \
  # Self-update npm ahead of the next official base image rebuild - the
  # bundled npm on this base image ships a tar version with a known
  # critical CVE, fixed in the npm release below.
  && npm install -g npm@latest \
  && npm cache clean --force \
  && rm -rf /var/cache/apk/*

WORKDIR /app

COPY --chown=root:root scripts/entrypoint.sh /usr/local/bin/entrypoint.sh
COPY --chown=root:root scripts/healthcheck.sh /usr/local/bin/healthcheck.sh

RUN chmod +x /usr/local/bin/entrypoint.sh /usr/local/bin/healthcheck.sh

HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
  CMD ["/usr/local/bin/healthcheck.sh"]

USER node

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["node"]

# STAGE 1: PRODUCTION
# ================
FROM base AS prod

LABEL stage="prod" \
  description="Production-ready Node.js 24"

ENV BUILD_STAGE=prod

COPY --chown=root:root config/prod/npm.conf /etc/npmrc
COPY --chown=root:root config/prod/node.prod.json /usr/local/etc/node-config.json

# STAGE 2: DEVELOPMENT
# ================
FROM base AS dev

LABEL stage="dev" \
  description="Development Node.js 24 with dev tools"

USER root

ENV BUILD_STAGE=dev \
  NODE_ENV=development \
  NPM_CONFIG_LOGLEVEL=info \
  NODE_OPTIONS="--max-old-space-size=1024 --inspect=0.0.0.0:9229" \
  CHOKIDAR_USEPOLLING=true

RUN apk add --no-cache \
  git=2.54.1-r0 \
  openssh-client-default=10.3_p1-r2 \
  curl=8.23.0-r0 \
  unzip=6.0-r16 \
  build-base=0.5-r4 \
  python3=3.14.10-r2 \
  make=4.4.1-r4 \
  g++=15.2.0-r5 \
  vim=9.2.1352-r0 \
  jq=1.8.2-r0 \
  gnupg=2.4.9-r1 \
  shellcheck=0.11.0-r1 \
  && npm install -g \
  nodemon \
  pm2 \
  typescript \
  ts-node \
  markdownlint-cli2 \
  typedoc \
  && mkdir -p /home/node/.cache /home/node/.npm \
  && chown -R node:node /home/node \
  && npm cache clean --force

COPY --chown=root:root config/dev/node.dev.json /usr/local/etc/node-config.json
COPY --chown=root:root scripts/dev-setup.sh /usr/local/bin/dev-setup.sh
COPY --chown=root:root scripts/healthcheck-dev.sh /usr/local/bin/healthcheck-dev.sh

RUN chmod +x /usr/local/bin/dev-setup.sh /usr/local/bin/healthcheck-dev.sh

USER node

RUN /usr/local/bin/dev-setup.sh

HEALTHCHECK --interval=30s --timeout=15s --start-period=10s --retries=3 \
  CMD ["/usr/local/bin/healthcheck-dev.sh"]

EXPOSE 9229 24678

CMD ["npm", "run", "dev"]

# STAGE 3: TEST
# ================
FROM base AS test

LABEL stage="test" \
  description="Test Node.js 24 with vitest and coverage"

USER root

ENV BUILD_STAGE=test \
  NODE_ENV=test \
  CI=true

# Install the tools of the tests: the stage starts from base, not from dev
RUN apk add --no-cache \
  git=2.54.1-r0 \
  jq=1.8.2-r0 \
  shellcheck=0.11.0-r1 \
  && npm install -g \
  vitest \
  @vitest/coverage-v8 \
  c8 \
  && mkdir -p /home/node/.cache /home/node/.npm /home/node/test-results /home/node/coverage \
  && chown -R node:node /home/node \
  && npm cache clean --force

COPY --chown=root:root config/test/node.test.json /usr/local/etc/node-config.json
COPY --chown=root:root scripts/healthcheck-test.sh /usr/local/bin/healthcheck-test.sh

RUN chmod +x /usr/local/bin/healthcheck-test.sh

USER node

HEALTHCHECK --interval=30s --timeout=20s --start-period=15s --retries=3 \
  CMD ["/usr/local/bin/healthcheck-test.sh"]

CMD ["npm", "test"]
