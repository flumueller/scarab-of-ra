FROM node:22-bookworm-slim AS dependencies
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --omit=dev && npm cache clean --force

FROM node:22-bookworm-slim AS runtime
# Require the Bookworm fixes for CVE-2025-6020 (PAM) and CVE-2026-124851 (Zstandard).
RUN set -e; pam_packages="libpam0g libpam-modules libpam-modules-bin libpam-runtime"; \
    apt-get update \
    && apt-get install -y --no-install-recommends --only-upgrade libzstd1 $pam_packages \
    && dpkg --compare-versions "$(dpkg-query -W -f='${Version}' libzstd1)" ge 1.5.4+dfsg2-5+deb12u1 \
    && for package in $pam_packages; do \
        dpkg --compare-versions "$(dpkg-query -W -f='${Version}' "$package")" ge 1.5.2-6+deb12u3 || exit 1; \
    done \
    && rm -rf /var/lib/apt/lists/*
# Keep the package manager and its dependencies out of production.
RUN rm -rf /usr/local/lib/node_modules/npm /usr/local/bin/npm /usr/local/bin/npx \
    && ! command -v npm && ! command -v npx
WORKDIR /app
COPY --from=dependencies --chown=node:node /app/node_modules ./node_modules
COPY --chown=node:node package.json ./
COPY --chown=node:node backend ./backend
COPY --chown=node:node db ./db
COPY --chown=node:node dist ./dist
COPY --chown=node:node server.mjs ./
ENV NODE_ENV=production HOST=0.0.0.0 PORT=4173
USER node
EXPOSE 4173
HEALTHCHECK --interval=30s --timeout=5s --start-period=15s CMD node -e "fetch('http://127.0.0.1:4173/healthz').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))"
CMD ["node", "server.mjs"]
