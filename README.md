# Helm chart for [`git-pages`](git-pages)

[![Latest version](https://git.bartoostveen.nl/bart/git-pages-chart/badges/release.svg?style=for-the-badge)](https://git.bartoostveen.nl/bart/git-pages-chart/releases/latest)
![Latest release](https://git.bartoostveen.nl/bart/git-pages-chart/badges/workflows/publish.yml/badge.svg?label=Latest%20release&style=for-the-badge)
![Build](https://git.bartoostveen.nl/bart/git-pages-chart/badges/workflows/check.yml/badge.svg?label=Build&style=for-the-badge)

## How to use

<details>
<summary>Using Helm</summary>

```shell
helm repo add git.bartoostveen.nl https://git.bartoostveen.nl/api/packages/bart/helm
helm repo update

helm install git-pages git.bartoostveen.nl/git-pages
```

</details>

<details open>
<summary>Using Kustomize</summary>

In your `kustomization.yaml`:

```yaml
kind: Kustomization

helmCharts:
  - name: git-pages
    repo: https://git.bartoostveen.nl/api/packages/bart/helm
    version: 1.3.0
    releaseName: git-pages
    namespace: git-pages
    includeCRDs: false
    valuesFile: values.yaml
```

The version in the example above is likely to be out of date, so replace it
with the following version to use the latest:

[![Latest version](https://git.bartoostveen.nl/bart/git-pages-chart/badges/release.svg?style=for-the-badge)](https://git.bartoostveen.nl/bart/git-pages-chart/releases/latest)
</summary>

Then, see [`values.yaml`](./git-pages/values.yaml) for an example on how to configure
[`git-pages`](git-pages) for your Kubernetes cluster.
A Markdown version of values.yaml is [in the `git-pages` directory](git-pages).

More information: <https://git.bartoostveen.nl/bart/-/packages/helm/git-pages/>

## License

This Helm chart is licensed under the [MIT License](./LICENSE).
[`git-pages`](git-pages) is licensed under the
[0-clause BSD license](git-pages-license).

[git-pages]: https://codeberg.org/git-pages/git-pages
[git-pages-license]: https://codeberg.org/git-pages/git-pages/src/branch/main/LICENSE.txt
