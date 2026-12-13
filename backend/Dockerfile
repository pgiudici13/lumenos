# Compila il binario in un contenitore con l'SDK, poi lo copia in uno slim.
FROM dart:stable AS compilazione

WORKDIR /app
COPY pubspec.yaml pubspec.lock ./
RUN dart pub get
COPY . .
RUN mkdir -p /app/build \
    && dart compile exe bin/lumenos.dart -o /app/build/lumenos

FROM debian:13-slim

RUN apt-get update \
    && apt-get install -y --no-install-recommends curl ca-certificates \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --system --uid 10001 --home /srv/lumenos --shell /usr/sbin/nologin lumenos

COPY --from=compilazione /app/build/lumenos /opt/lumenos/lumenos
RUN mkdir -p /srv/lumenos/config /srv/lumenos/cache /srv/lumenos/musica /srv/lumenos/videosorveglianza \
    && chown -R lumenos:lumenos /srv/lumenos

USER lumenos
WORKDIR /opt/lumenos
EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD curl -fsS http://127.0.0.1:8080/salute || exit 1

ENTRYPOINT ["/opt/lumenos/lumenos"]
CMD ["--config", "/srv/lumenos/config/config.json", "--dati", "/srv/lumenos", "--porta", "8080"]
