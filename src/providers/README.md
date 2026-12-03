Installing Custom Providers
===========================

Files in this directory are used to add custom provider JAR files to Keycloak.

Adding new providers to this directory will take effect only after a new build.

SPSH Protocol Mappers
--------------------

The SPSH OIDC and SAML mappers are not stored in this directory. The [Dockerfile](../../Dockerfile)
downloads a released `keycloak-providers-<version>.jar` from
[dbildungs-iam-keycloak-providers](https://github.com/dbildungsplattform/dbildungs-iam-keycloak-providers/releases)
into `/opt/keycloak/providers/keycloak-providers.jar` and verifies its SHA256 checksum.
The version and checksum are pinned by `ARG PROVIDERS_VERSION` and `ARG PROVIDERS_SHA256`.

A provider release opens a pull request that updates both values. To pin a release by hand, run:

```bash
./scripts/update-providers-version.sh 1.9.0
```

Do not add SPSH mapper JARs (`keycloak-providers-*.jar`, `spsh-mapper-provider.jar`) to this directory:
different builds of the same `com.spsh` classes and protocol mapper registrations must not be present in the image.

