# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

### Changed

- Dependency updates
  - Upgrade `jenkins-shared-library` from `1.3.0` to `2.1.1`.

### Fixed

## [1.1.2] - 2026-12-28

### Changed

- Dependency updates
  - Upgrade `jenkins-shared-library` from `1.2.0` to `1.3.0`.

## [1.1.1] - 2026-12-26

### Changed

- [DEVSECOPS-251](https://raulstechtips.atlassian.net/browse/DEVSECOPS-251)
  - Reduce the lifetime of the server certificate from 1 year to 90 days, so that it cannot live longer than the intermediate CA. The new values `certificate.duration` and `certificate.renewBefore` set the lifetime and the renewal time.

## [1.1.0] - 2026-12-25

### Changed

- [DEVSECOPS-251](https://raulstechtips.atlassian.net/browse/DEVSECOPS-251)
  - Read the internal CA from the Secret `raulstechtips-internal-ca-key-pair`, which trust-manager creates with only `ca.crt`. Install trust-manager and its `Bundle` before this version.

- [DEVSECOPS-250](https://raulstechtips.atlassian.net/browse/DEVSECOPS-250)
  - Upgrade `jenkins-shared-library` from `1.1.0` to `1.2.0`.

- Hotfix: Upgrade `jenkins-shared-library` from `1.0.0` to `1.1.0`.

### Removed

- [DEVSECOPS-251](https://raulstechtips.atlassian.net/browse/DEVSECOPS-251)
  - Remove the `InfisicalStaticSecret` `minio-ca` and the value `infisical.caPath`. After the upgrade, delete the `minio-ca` objects by hand.

## [1.0.0] - 2026-12-12

### Added

- [DEVSECOPS-235](https://raulstechtips.atlassian.net/browse/DEVSECOPS-235)
    - Add `activeProfile` (default `prod`, `global.activeProfile` wins). With `prod`, the NetworkPolicy `<release>-silo` denies all traffic to and from the Silo pods, then allows: ingress from Traefik on 9000 and 9001 and from the other Silo pods on 9000; egress to DNS, the other Silo pods, Traefik and `networkPolicy.extraEgress`.

- [DEVSECOPS-229](https://raulstechtips.atlassian.net/browse/DEVSECOPS-229)
    - The silo chart dependency (`oci://ghcr.io/raulstechtips/charts/silo` 7.0.5, from pgsty/silo `RELEASE.2026-11-12T00-00-00Z`) with the image `docker.io/pgsty/silo`.
    - An InfisicalStaticSecret for the root and OIDC credentials (`minio-credentials`) and one for the internal CA (`minio-ca`, `ca.crt` only).

### Changed

- [DEVSECOPS-245](https://raulstechtips.atlassian.net/browse/DEVSECOPS-245)
    - Fix CHANGELOG format.
    - Update Shared Jenkins Library to 1.0.0

- [DEVSECOPS-239](https://raulstechtips.atlassian.net/browse/DEVSECOPS-239)
    - Set `argo-release-targets` in `project-pipeline-config.yaml`. When `argo-deploy` is on, a release opens a `cluster-config` pull request for `argo/prod/minio.yaml`. The library no longer uses `project-name` as a default target.

- [DEVSECOPS-235](https://raulstechtips.atlassian.net/browse/DEVSECOPS-235)
    - Run Silo with a read-only root filesystem and an emptyDir on `/tmp`.
    - Run Silo with the namespace `default` ServiceAccount, which this chart writes with `automountServiceAccountToken: false`, instead of `silo-sa`. Silo does not call the Kubernetes API.

- [DEVSECOPS-229](https://raulstechtips.atlassian.net/browse/DEVSECOPS-229)
    - The chart deploys Silo instead of a MinIO Operator Tenant: 3 pods with 2 drives of 30Gi each, TLS between the pods with the internal CA, and IngressRoutes to `minio:9000` and `minio-console:9001`.
    - `argo-deploy` is off, so that the dev Tenant does not change.

### Removed

- [DEVSECOPS-229](https://raulstechtips.atlassian.net/browse/DEVSECOPS-229)
    - The copied MinIO tenant chart templates, `poolDefaults` and the `config.env` Secret.

## [0.1.0] - 2026-11-08

[Unreleased]: https://github.com/raulstechtips/minio/compare/1.1.2...HEAD
[1.1.2]: https://github.com/raulstechtips/minio/compare/1.1.1...1.1.2
[1.1.1]: https://github.com/raulstechtips/minio/compare/1.1.0...1.1.1
[1.1.0]: https://github.com/raulstechtips/minio/compare/1.0.0...1.1.0
[1.0.0]: https://github.com/raulstechtips/minio/compare/0.1.0...1.0.0
[0.1.0]: https://github.com/raulstechtips/minio/releases/tag/0.1.0
