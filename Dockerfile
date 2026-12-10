# syntax=docker/dockerfile:1

# Released SPSH provider JAR from dbildungs-iam-keycloak-providers.
# Updated automatically by the providers release workflow via scripts/update-providers-version.sh.
# The providers CI replaces this stage with a locally built JAR (docker build --build-context spsh-providers=<dir>).
FROM scratch AS spsh-providers
ARG PROVIDERS_VERSION=1.9.0
ARG PROVIDERS_SHA256=0000000000000000000000000000000000000000000000000000000000000000
ADD --checksum=sha256:${PROVIDERS_SHA256} \
    https://github.com/dbildungsplattform/dbildungs-iam-keycloak-providers/releases/download/v${PROVIDERS_VERSION}/keycloak-providers-${PROVIDERS_VERSION}.jar \
    /keycloak-providers.jar

# Keycloak base image with dbildungs-iam-keycloak extensions
FROM quay.io/keycloak/keycloak:26.8.2-3 AS base

# Copy dbildungs-iam-keycloak specific extensions (providers, themes, etc.)
COPY src/providers/ /opt/keycloak/providers/
COPY --from=spsh-providers --chmod=644 /keycloak-providers.jar /opt/keycloak/providers/keycloak-providers.jar
COPY src/themes/ /opt/keycloak/themes/

#  Build Stage
FROM base AS build

# Set Keycloak settings for developer mode
ENV KC_HEALTH_ENABLED=true \
    KC_METRICS_ENABLED=true \
    KC_DB=dev-file \
    KC_CACHE=local \
    KC_FEATURES_DISABLED=impersonation,par

# Build Keycloak
RUN /opt/keycloak/bin/kc.sh build

# Development Run Stage
FROM build AS development

# Set work directory
WORKDIR /opt/keycloak

# Copy necessary files
COPY --from=build /opt/keycloak/lib/quarkus/ /opt/keycloak/lib/quarkus/

# Generate auto-generated keys for HTTPS in developer mode
RUN keytool -genkeypair -storepass password -storetype PKCS12 -keyalg RSA -keysize 2048 \
    -dname "CN=dbildungs-iam-server" -alias dbildungs-iam-server \
    -ext "SAN:c=DNS:localhost,IP:127.0.0.1" -validity 365 -keystore conf/server.keystore

# Set entrypoint for development mode
ENTRYPOINT ["/opt/keycloak/bin/kc.sh", "start-dev"]

# Deployment image
FROM base AS deployment-build

# Set Keycloak settings for deployment mode
ENV KC_HEALTH_ENABLED=true \
    KC_METRICS_ENABLED=true \
    KC_DB=postgres \
    KC_FEATURES_DISABLED=impersonation,par \
    KC_CACHE=ispn \
    KC_CACHE_STACK=kubernetes \
    DISABLE_EXTERNAL_ACCESS=true \
    KC_EVENT_METRICS_USER_ENABLED=true \
    KC_EVENT_METRICS_USER_EVENTS=login \
    KC_EVENT_METRICS_USER_TAGS=clientId \
    KC_SPI_EVENTS_LISTENER_JBOSS_LOGGING_SUCCESS_LEVEL=info \
    KC_LOG_CONSOLE_OUTPUT=json

# Build Keycloak for deployment
RUN /opt/keycloak/bin/kc.sh build

# Deployment Run Stage
FROM deployment-build AS deployment

# Set work directory
WORKDIR /opt/keycloak

# Copy necessary files
COPY --from=deployment-build /opt/keycloak/lib/quarkus/ /opt/keycloak/lib/quarkus/

# Set entrypoint for deployment mode
ENTRYPOINT ["/opt/keycloak/bin/kc.sh", "start"]
