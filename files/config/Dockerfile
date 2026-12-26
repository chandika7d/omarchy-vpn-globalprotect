# Image turunan dari yuezk/globalprotect-openconnect (gpclient, Alpine) + iptables (untuk MASQUERADE host→tunnel)
# dan entrypoint yang membungkus gpclient dengan kredensial dari env (password lewat stdin, bukan argumen).
ARG GP_BASE_TAG=latest
FROM yuezk/globalprotect-openconnect:${GP_BASE_TAG}

RUN apk add --no-cache iptables

COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod 755 /usr/local/bin/entrypoint.sh

# gpclient harus jalan sebagai root (tun + route); image asli sudah root.
ENTRYPOINT ["/bin/sh", "/usr/local/bin/entrypoint.sh"]
