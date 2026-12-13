# Solo il binario, niente compilazione: il mini PC non deve avere l'SDK Dart.
# `installa.sh` copia il binario giusto (arm64 o x64) in `bin/lumenos`.
FROM debian:13-slim

RUN apt-get update \
    && apt-get install -y --no-install-recommends curl ca-certificates \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --system --uid 10001 --home /srv/lumenos --shell /usr/sbin/nologin lumenos

COPY bin/lumenos /opt/lumenos/lumenos
COPY config/config.json /srv/lumenos/config/config.json
RUN mkdir -p /srv/lumenos/cache /srv/lumenos/musica /srv/lumenos/videosorveglianza \
    && chown -R lumenos:lumenos /srv/lumenos

USER lumenos
WORKDIR /opt/lumenos
EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD curl -fsS http://127.0.0.1:8080/salute || exit 1

ENTRYPOINT ["/opt/lumenos/lumenos"]
CMD ["--config", "/srv/lumenos/config/config.json", "--dati", "/srv/lumenos", "--porta", "8080"]
