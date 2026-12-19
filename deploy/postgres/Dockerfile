FROM postgres:16.16-alpine3.24@sha256:39c81b2e7ff2cfdfbe6397eb75bffe03963fe596e17cfe73c0836fc6a8a79ca3
RUN apk add --no-cache 'libcrypto3>=3.5.10-r0' 'libssl3>=3.5.10-r0' 'libxml2>=2.13.9-r5' 'su-exec>=0.3-r0' \
    && test "$(readlink /usr/local/bin/su-exec)" = gosu \
    && rm /usr/local/bin/su-exec /usr/local/bin/gosu \
    && sed -i 's|exec gosu postgres |exec /sbin/su-exec postgres |' /usr/local/bin/docker-entrypoint.sh \
    && grep -q 'exec /sbin/su-exec postgres ' /usr/local/bin/docker-entrypoint.sh \
    && ! grep -w gosu /usr/local/bin/docker-entrypoint.sh \
    && bash -n /usr/local/bin/docker-entrypoint.sh \
    && test "$(/sbin/su-exec postgres id -u)" = 70
