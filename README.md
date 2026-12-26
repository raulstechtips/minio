# minio

Helm chart `minio`: [Silo](https://github.com/pgsty/silo), a maintained fork of the MinIO server, for the cluster.

## Purpose

One Helm release makes one Silo cluster and everything that belongs to it:

- Silo, from the upstream silo chart (dependency `silo`): a StatefulSet `minio` with its Services `minio` (S3 API, port 9000), `minio-svc` (headless, used between the pods) and `minio-console` (port 9001), and a PodDisruptionBudget.
- One `InfisicalStaticSecret` that writes the credentials Secret (`minio-credentials`) from Infisical: the root user and password, and with OIDC on also the OIDC client ID and secret.
- A cert-manager `Certificate` (`minio-tls`) for the Services and the pod names, from the internal CA.
- One Traefik `IngressRoute` per host: one for the console, and one for each S3 API host.

Silo keeps the S3 API, the `MINIO_*` settings, the `/minio/*` routes and the data format of MinIO. Clients use it as they use MinIO. The chart does not use the MinIO Operator.

The chart is published to GHCR (`oci://ghcr.io/raulstechtips/charts/minio`), and not to Harbor, because Harbor stores its registry data in this object store.

## The silo dependency

pgsty does not publish the silo chart to a Helm repository; it is only in the git repository (`helm/silo`). We push an unchanged copy of it to `oci://ghcr.io/raulstechtips/charts/silo`, and `Chart.yaml` uses that copy. The Silo image comes straight from `docker.io/pgsty/silo`.

| | Value |
| --- | --- |
| Silo release tag | `RELEASE.2026-11-12T00-00-00Z` |
| silo chart version | `7.0.5` |
| Image | `docker.io/pgsty/silo:RELEASE.2026-11-12T00-00-00Z` |

### Push a new silo chart version

Do these steps on your computer when a new Silo release is out. Read the Silo release notes first.

1. Set the tag of the new release:

   ```bash
   TAG=RELEASE.2026-11-12T00-00-00Z
   ```

2. Get the chart at that tag and package it without changes:

   ```bash
   git clone --depth 1 --branch "$TAG" https://github.com/pgsty/silo.git /tmp/silo
   helm package /tmp/silo/helm/silo -d /tmp
   ```

   The output shows the chart version, for example `/tmp/silo-7.0.5.tgz`.

3. Push it to GHCR (you must be logged in to `ghcr.io` with permission to write packages):

   ```bash
   helm push /tmp/silo-<chart version>.tgz oci://ghcr.io/raulstechtips/charts
   ```

4. In `charts/Chart.yaml`, set the `silo` dependency `version` to the new chart version. In `charts/values.yaml`, set `silo.image.tag` to the new release tag (the silo chart `appVersion`).
5. Compare the new silo `values.yaml` and templates with the old ones, and change `charts/values.yaml` if a default changed. Then run the checks in [CI](#ci).
6. Delete `/tmp/silo` and the package.

## Values of this chart

Every value under `silo:` is a value of the upstream silo chart. `charts/values.yaml` sets only the values that differ from the silo defaults:

| Value | This chart | Why |
| --- | --- | --- |
| `silo.fullnameOverride` | `minio` | Object names `minio`, `minio-svc`, `minio-console`. The certificate names and the IngressRoute services come from it |
| `silo.image` | `docker.io/pgsty/silo`, the release tag | Image and chart change together |
| `silo.replicas`, `pools`, `drivesPerNode` | `3`, `1`, `2` | One erasure set of 6 drives, default parity EC:3. Do not change them after the first install |
| `silo.persistence` | `30Gi`, `longhorn-storage-class-local` | 6 drives of 30Gi: about 86Gi usable at EC:3 |
| `silo.existingSecret` | `minio-credentials` | The root user and password come from Infisical, never from values |
| `silo.tls` | on, `minio-tls`, keys `tls.crt` and `tls.key` | TLS for the API, the console and the traffic between the pods |
| `silo.trustedCertsSecret` | `raulstechtips-internal-ca-key-pair` | Each pod trusts the internal CA. trust-manager creates this Secret with only `ca.crt`. The silo chart mounts every key of it into `certs/CAs` |
| `silo.oidc` | off, client keys in `minio-credentials`, `redirectUri: ""`, display name `Keycloak` | The silo 7.0.5 default `redirectUri` is a placeholder URL |
| `silo.environment` | `MINIO_IDENTITY_OPENID_REDIRECT_URI_DYNAMIC: "on"` | The login redirect follows the host in the browser |
| `silo.metrics.serviceMonitor.public` | `false` | The silo default `true` makes the metrics endpoint open without authentication |
| `silo.podDisruptionBudget` | on, `maxUnavailable: 1` | A node drain stops one silo pod at a time |
| `silo.resources` | requests 250m CPU, 1Gi memory; limit 5Gi memory, no CPU limit; ephemeral storage 500Mi | |
| `silo.containerSecurityContext` | non-root, no privilege escalation, all capabilities dropped, `RuntimeDefault` seccomp, read-only root filesystem | Pod Security `restricted` |
| `silo.extraVolumes`, `extraVolumeMounts` | emptyDir on `/tmp` | The only writable path outside the drives, with the read-only root filesystem |
| `silo.serviceAccount.create` | `false` | The pods use the namespace `default` ServiceAccount. This chart writes it with `automountServiceAccountToken: false`, because Silo does not call the Kubernetes API. The silo chart sets `serviceAccountName` only when it creates its own ServiceAccount |
| `silo.affinity` | required pod anti-affinity on `kubernetes.io/hostname` (`app: silo`) | One pod per node |

The values of this chart:

| Value | Default | Purpose |
| --- | --- | --- |
| `activeProfile` | `prod` | `prod` renders the NetworkPolicy `<release>-silo`. `dev` renders none. `global.activeProfile` wins |
| `networkPolicy.traefik.*` | `traefik`, `app.kubernetes.io/name: traefik`, `websecurePort: 8443` | Traefik pods: the only ingress source, and the egress path to Keycloak and the API host |
| `networkPolicy.extraEgress` | `[]` | More egress rules (NetworkPolicy egress rule list), for example bucket replication or notification targets outside the cluster |
| `infisical.authRef` | `infisical-dev-universal-auth` in `default` | The `InfisicalAuth` to use |
| `infisical.projectSlug`, `environmentSlug` | `k3s-ntpo`, `prod` | The Infisical project and environment |
| `infisical.refreshInterval` | `1m` | How often the operator reads Infisical |
| `infisical.credentialsPath` | `/minio` | Folder with `MINIO_ROOT_USER`, `MINIO_ROOT_PASSWORD` and, with OIDC on, `MINIO_IDENTITY_OPENID_CLIENT_ID` and `MINIO_IDENTITY_OPENID_CLIENT_SECRET`. Sub-folders are not read |
| `certificate.issuerRef` | `raulstechtips-internal-ca-issuer` (`ClusterIssuer`) | The cert-manager issuer |
| `certificate.organization` | `raulstechtips` | The certificate subject organization |
| `certificate.duration`, `certificate.renewBefore` | `2160h`, `720h` | Lifetime of the server certificate, and how long before its end cert-manager renews it. Keep the lifetime shorter than 120 days, or the certificate can live longer than the intermediate CA. |
| `ingressRoute.enabled` | `false` | Make the IngressRoutes |
| `ingressRoute.entryPoints`, `ingressClass` | `[websecure]`, `traefik-external` | Defaults for each host |
| `ingressRoute.middlewares`, `tlsSecretName` | `[]`, `""` | Defaults for each host |
| `ingressRoute.console.host` | `""` | The console host (object `minio-ingress-console`, to `minio-console:9001`). Empty: no console route |
| `ingressRoute.api.hosts` | `[]` | The S3 API hosts. Each entry: `name` (object `minio-ingress-api-<name>`, to `minio:9000`), `host`, and optional `entryPoints`, `ingressClass`, `middlewares`, `tlsSecretName` |

With the `prod` profile, the Silo pods get a default deny, then:

| Direction | Allowed |
| --- | --- |
| Ingress | Traefik on 9000 and 9001; the other Silo pods on 9000 |
| Egress | DNS; the other Silo pods on 9000; Traefik 8443 (Keycloak OIDC, and the console calls `MINIO_SERVER_URL`); `networkPolicy.extraEgress` |

There is no public internet and no API server egress. Every client (Harbor, Jenkins, scripts, browsers) must use the Traefik hosts, not the `minio` Service.

Silo reads the credentials and the settings only when a pod starts. After you change a value in Infisical, restart the StatefulSet.

## Use it from Argo CD

```yaml
spec:
  sources:
    - repoURL: ghcr.io/raulstechtips/charts
      chart: minio
      targetRevision: <chart version>
      helm:
        releaseName: minio
        valueFiles:
          - $values/apps/prod/minio.yaml
  destination:
    namespace: minio
```

A values file for one environment:

```yaml
silo:
  oidc:
    enabled: true
    configUrl: https://keycloak.example.com/realms/example/.well-known/openid-configuration
  environment:
    # The first API host and the console host.
    MINIO_SERVER_URL: https://s3-api.example.com
    MINIO_BROWSER_REDIRECT_URL: https://s3.example.com
ingressRoute:
  enabled: true
  middlewares:
    - name: default-headers
      namespace: default
  tlsSecretName: example-tls
  console:
    host: s3.example.com
  api:
    hosts:
      - name: prod
        host: s3-api.example.com
```

`MINIO_SERVER_URL` is the URL that the console uses for S3 calls, the OIDC login and Share links. Set it to the first API host. `MINIO_BROWSER_REDIRECT_URL` is the console host. Add the console host to the valid redirect URIs and web origins of the Keycloak client.

## Before first install

These must already exist. The chart reads them, but never creates them:

- The `InfisicalAuth` in `infisical.authRef`, and the keys above in Infisical at `infisical.credentialsPath`.
- The Secret `raulstechtips-internal-ca-key-pair` with only `ca.crt`, from the trust-manager `Bundle`.
- The cert-manager issuer in `certificate.issuerRef`.
- Each TLS Secret in the IngressRoute settings, in the release namespace.
- The storage class in `silo.persistence.storageClass`.

## Managed by hand

The chart does not manage the data inside Silo. Make and change these in the console or with the Jenkins MinIO jobs:

- Buckets, versioning, anonymous (public) access, quotas and lifecycle rules.
- Users, policies and access keys.

The silo chart values `buckets`, `users`, `policies`, `svcaccts` and `customCommands` stay empty, so the silo post-install job does not run.

## CI

`Jenkinsfile` runs `clusterConfigurablePipeline()` from the shared library with `project-pipeline-config.yaml`:

- `helm dependency build`, then `helm lint --strict` with the default values and with `charts/ci/all-on-values.yaml` (every feature on, dummy values).
- `helm unittest` (`charts/tests/`), including tests of the rendered silo StatefulSet.
- `kubeconform -strict` with the Datree CRD schemas.
- Trivy and opengrep scans, then the chart is published to GHCR.
- `argo-deploy` is off: the dev cluster keeps the old MinIO Tenant chart, and the prod Application version is set by hand in `cluster-config`.

Run the checks on your computer:

```bash
helm dependency build charts
helm lint --strict charts
helm lint --strict charts -f charts/ci/all-on-values.yaml
helm unittest charts
```
