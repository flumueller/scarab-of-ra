FROM node:22-bookworm-slim AS dependencies
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --omit=dev && npm cache clean --force

FROM node:22-bookworm-slim AS runtime
# Upgrade installed Bookworm runtime packages and enforce the security fix versions.
RUN set -eu; \
    pam_packages="libpam0g libpam-modules libpam-modules-bin libpam-runtime"; \
    libc_packages="libc6 libc-bin"; \
    util_packages="libblkid1 libmount1 libsmartcols1 libuuid1 mount util-linux util-linux-extra"; \
    apt-get update; \
    apt-get install -y --no-install-recommends --only-upgrade bsdutils libzstd1 $pam_packages $libc_packages $util_packages; \
    check_version() { dpkg --compare-versions "$(dpkg-query -W -f='${Version}' "$1")" ge "$2"; }; \
    check_version libzstd1 1.5.4+dfsg2-5+deb12u1; \
    for pkg in $pam_packages; do check_version "$pkg" 1.5.2-6+deb12u3; done; \
    for pkg in $libc_packages; do check_version "$pkg" 2.36-9+deb12u15; done; \
    check_version bsdutils 1:2.38.1-5+deb12u4; \
    for pkg in $util_packages; do check_version "$pkg" 2.38.1-5+deb12u4; done; \
    rm -rf /var/lib/apt/lists/*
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
