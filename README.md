# dbildungs-iam-keycloak

dbildungs-iam-keycloak is a customized [`Keycloak`](https://github.com/keycloak/keycloak) docker image for the [dBildungscloud-iam-server](https://github.com/dBildungsplattform/dbildungs-iam-server).

Images for local development or production are build for each Git tag via GitHub Actions.

## Automtic image build and scan for development
On every push to a branch (except main) a GitHub Workflow builds, uploads (to GHCR) and scans the image (with trivy). The image is tagged with the ticket extracted from the branch name. The trivy scan results are available under Security -> Code scanning -> Filter: "is:open branch:\<branch\>".

After a merge to main a GitHub Workflow builds, uploads (to GHCR) and scans the image (with trivy). The image is tagged with the short commit hash and "latest". The trivy scan results are available under Security -> Code scanning.

The latest image on GHCR is scanned with trivy every night.

## SPSH providers

The SPSH OIDC and SAML mappers are released in [dbildungs-iam-keycloak-providers](https://github.com/dbildungsplattform/dbildungs-iam-keycloak-providers). The [Dockerfile](./Dockerfile) downloads the release pinned by `ARG PROVIDERS_VERSION` and verifies it against `ARG PROVIDERS_SHA256`; provider JARs are not committed here.

- A provider release opens a pull request here that updates both values. To pin a release by hand, run `./scripts/update-providers-version.sh <version>`.
- Before an image is published, the [provider integration test](./.github/workflows/provider-integration-test.yml) builds the development image and runs `scripts/integration-test.sh` from the matching provider tag against it, using a stubbed SPSH backend.
- To test a locally built provider JAR, run `./build-dev.sh <path/to/keycloak-providers.jar>`.

## Keycloak version updates

When changing the Keycloak version in the [Dockerfile](./Dockerfile), also update `keycloak.version` in the [dbildungs-iam-keycloak-providers pom.xml](https://github.com/dbildungsplattform/dbildungs-iam-keycloak-providers/blob/main/pom.xml) to match the Keycloak product version. Image revision suffixes are not part of the Maven dependency version.

The provider integration test in this repository checks the currently pinned provider release against the new Keycloak version. The providers CI fails until `keycloak.version` matches this Dockerfile; release a new provider version afterwards so the provider is built against the new Keycloak version.

## Manual build for local development image

Following steps are intent to build the container for local development purpose.

### Build steps (development)

You may use a pre-build image from [`GitHub Packages`](https://github.com/orgs/hpi-schul-cloud/packages?repo_name=dbildungs-iam). To build the container on your own execute following command:

```bash
docker build --load --target development -t dbildungsplattform/dbildungs-iam-keycloak/dev .
```

To create the container execute following command:

```bash
docker create --name dbildungs-iam-keycloak -p 8080:8080 -p 8443:8443 -e KEYCLOAK_ADMIN=admin -e KEYCLOAK_ADMIN_PASSWORD=admin dbildungsplattform/dbildungs-iam-keycloak/dev:latest
```

To start (or stop) the container execute following command:

```bash
docker start dbildungs-iam-keycloak
```

```bash
docker stop dbildungs-iam-keycloak
```

The Keycloak Admin Console will be available at [`http://localhost:8080`](http://localhost:8080) or [`https://localhost:8443`](https://localhost:8443). You may login into the instance with username `admin` and password `admin`.

### Keycloak configuration

The developer build is configured to start Keycloak in developer mode. It is configured without proxy or clustering capabilities (discovery, replication, fail-over). It'll use a local flat-file database, has self-signed certificates for TLS, and exposes [`metrics`](http://localhost:8080/metrics).

## Manual build for production image

Note, the production image can not be used locally without setting up an TLS termination proxy. Following steps are intent to build the container for production purpose to test it locally. For your development environment you want to make use of the [`development image`](#manual-build-for-local-development-image).

The production image is build automatically. You may use a pre-build image from [`GitHub Packages`](https://github.com/dBildungsplattform/dbildungs-iam-keycloak/pkgs/container/dbildungs-iam-keycloak).

### Build steps (production)

To build the container execute following command:

```bash
docker build --target production -t schulcloud/dbildungs-iam-keycloak .
```

To use the container, e.g. to test it locally, you'll need a PostgresSQL database up and running. To start a PostgresSQL container execute following commands:

```bash
docker network create dbildungs-iam
docker run --name postgres --network=dbildungs-iam-keycloak -p 5432:5432 -e POSTGRES_PASSWORD=postgres -d postgres
```

Adjust, and execute following command to start the Keycloak production container for local testing:

```bash
docker create --name dbildungs-iam-keycloak --network=dbildungs-iam-keycloak -p 8080:8080 \
    -e KEYCLOAK_ADMIN=admin \
    -e KEYCLOAK_ADMIN_PASSWORD=admin \
    -e KC_DB_URL=jdbc:postgresql://postgres:5432/postgres \
    -e KC_DB_USERNAME=postgres \
    -e KC_DB_PASSWORD=postgres \
    -e KC_HTTP_ENABLED=true \
    -e KC_PROXY=edge \
    -e KC_HOSTNAME=localhost:8080 \
    schulcloud/dbildungs-iam:latest
```

To start (or stop) the container execute following command:

```bash
docker start dbildungs-iam-keycloak
```

```bash
docker stop dbildungs-iam-keycloak
```

The Keycloak Admin Console will be available at [`http://localhost:8080`](http://localhost:8080). To make use of the production image locally, you need to configure a TLS termination proxy (setup is beyond the scope of this document).

## Bcrypt Setup

To make use of BCrypt hashed passwords, the [`keycloak-bcrypt`](https://github.com/leroyguillaume/keycloak-bcrypt/) is used.

> The Bcrypt provider can be found [here](./src/providers). During build, it will be copied into the image and is
> available for late use.

- By default, the default Keycloak hashing provider will be used for password hashing
- To change the default behavior, login as admin under <http://localhost:8080>
- Under `Authentication -> Password Policy` create a new `Hashing Algorithm` entry with value `bcrypt`
- Optional: Under `Authentication -> Password Policy` create a new `Hashing Iterations` entry with your desired value, this will be used as cost for bcrypt and the default value is 10

## Structure

- `./src`: Folder containing Keycloak customization (e.g. plug-ins, themes)
- `./Dockerfile`: The multi-staged Dockerfile for develop or production build.
- `./build-dev.sh`: Builds the Keycloak image for local development, optionally with a local provider JAR.
- `./create-dev.sh`: Creates the Keycloak container for local development.
- `./scripts/update-providers-version.sh`: Pins a dbildungs-iam-keycloak-providers release in the Dockerfile.




## Manual Helm Chart Rollout
1. Make sure a DB exists
2. Create Secret in Cluster beforehand
3. Run Helm Install command


```
helm install --kubeconfig <path-to-kubeconfig> --namespace <namespace> dbildungs-iam-keycloak ./charts/dbildungs-iam-keycloak -f DB_NAME <db-name> -f KC_DB_USERNAME <kc-db-username>
```