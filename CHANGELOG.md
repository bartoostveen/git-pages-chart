# git-pages-chart

<!-- towncrier release notes start -->

# git-pages-chart 1.3.0 (2026-11-30)

## Features

- Add optional Caddy reverse proxy sidecar support for automated on-demand TLS provisioning via `git-pages` proxy port
- Added the new [`https` listener](https://codeberg.org/git-pages/git-pages/commit/468364e2959a647ec5b4c79c552c4252a0117242) to the example config
- Refactored the TOML configuration to be configurable/introspectable through YAML instead. This makes it possible to use production overlays with e.g. Kustomize. Migrate existing configurations by converting the TOML string in `gitPages.config` (in `values.yaml`) to YAML, without wrapping it in a string. Support for the plain text configuration will be removed in a future release.

## Misc

- Updated all Helm-related dependencies


# git-pages-chart 1.2.2 (2026-11-21)

## Features

- Updated `git-pages` to 0.10.2

## Misc

- Updated all Helm-related dependencies


# git-pages-chart 1.2.1 (2026-11-10)

No significant changes.


# git-pages-chart 1.2.0 (2026-11-02)

## Features

- Added `allow-expiration` config option to `limits` section in `gitPages.config` ConfigMap
- Updated `git-pages` to 0.10.1

## Bugfixes

- Removed blocking check if nixpkgs `git-pages` version is out of sync

## Misc

- (BREAKING) Renamed `caddy` to `proxy` in the `server` section in the `gitPages.config` ConfigMap


# git-pages-chart 1.1.0 (2026-10-05)

## Features

- Set the deployment strategy to `Recreate` by default.


# git-pages-chart 1.0.0 (2026-09-08)

## Features

- Initial release.
