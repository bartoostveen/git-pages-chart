{
  description = "Helm chart for git-pages";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    build-helm-chart = {
      url = "git+https://git.bartoostveen.nl/bart/build-helm-chart.nix";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
      inputs.treefmt-nix.follows = "treefmt-nix";
    };
  };

  outputs =
    inputs@{ flake-parts, ... }:

    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "x86_64-linux"
        "aarch64-darwin"
        "aarch64-linux"
      ];

      imports = [
        inputs.build-helm-chart.flakeModules.default
        inputs.build-helm-chart.flakeModules.treefmt
      ];

      perSystem =
        {
          pkgs,
          system,
          self',
          config,
          lib,
          ...
        }:

        let
          inherit (config.helmCharts) helmPackage;
          inherit (lib) getExe;

          root = toString ./.;
          chartReadmes = map (p: lib.removePrefix "${root}/" "${dirOf (toString p)}/README.md") (
            lib.filter (p: baseNameOf p == "Chart.yaml") (lib.filesystem.listFilesRecursive ./.)
          );
          chartValues = map (p: "${dirOf p}/values.yaml") chartReadmes;
        in
        {
          _module.args.pkgs = import inputs.nixpkgs {
            inherit system;
            overlays = [ inputs.build-helm-chart.overlays.default ];
          };

          treefmt = {
            # Formatters need internet access (thanks Helm)
            flakeCheck = false;

            programs.prettier.excludes = [ "**/values.schema.json" ] ++ chartReadmes;
            # TODO: move to build-helm-chart.nix
            settings.formatter.helm-schema = {
              command = getExe (
                pkgs.writeShellScriptBin "helm-schema-formatter" ''
                  set -e
                  for file in "$@"; do
                    pushd "$(realpath "$(dirname "$file")")"
                    ${getExe helmPackage} schema
                    ${getExe helmPackage} schema lint --strict
                    popd
                  done
                ''
              );
              includes = chartValues;
              priority = 10;
            };
            settings.formatter.helm-docs = {
              command = getExe (
                pkgs.writeShellApplication {
                  name = "helm-docs-formatter";
                  runtimeInputs = [
                    pkgs.coreutils
                    pkgs.diffutils
                  ];
                  text = ''
                    tmp=""
                    trap 'rm -f "$tmp"' EXIT

                    for readme in "$@"; do
                      dir="$(dirname "$readme")"
                      tmp="$(mktemp "$dir/.helm-docs-XXXXXX.md")"

                      ${getExe pkgs.helm-docs} --chart-search-root "$dir" --output-file "$(basename "$tmp")"
                      ${getExe pkgs.markdownlint-cli2} --fix "$tmp" || true
                      ${getExe config.treefmt.programs.prettier.package} --write "$tmp"

                      cmp -s "$tmp" "$readme" || cp "$tmp" "$readme"
                      rm -f "$tmp"
                    done
                  '';
                }
              );
              includes = chartReadmes;
            };
          };

          packages.update-appversion = pkgs.writeShellApplication {
            name = "update-appversion";
            runtimeInputs = [
              pkgs.jq
              pkgs.moreutils
              pkgs.curl
              pkgs.git
              pkgs.python3Packages.towncrier
            ];
            text = ''
              chart="git-pages/Chart.yaml"

              tag="$(curl -fsS 'https://codeberg.org/api/v1/repos/git-pages/git-pages/releases?draft=false&pre-release=false&limit=1' | jq -er '.[0].tag_name')"
              version="''${tag#v}"

              sed -i "s/^appVersion:.*/appVersion: $version/" "$chart"

              if git diff --quiet -- "$chart"; then
                echo "Already at $version"
                exit 0
              fi

              towncrier create +.feature -c "Updated \`git-pages\` to $version"
              nix fmt -- --no-cache
              git add git-pages/ changelog.d/
              git commit -m "feat: prepare for git-pages $version"
            '';
          };

          helmCharts = {
            helmPlugins = [
              pkgs.kubernetes-helmPlugins.helm-schema
            ];

            charts.git-pages = {
              path = ./git-pages;
              release.tagPrefix = "v";
              appPackage = pkgs.git-pages;
              extraChecks.e2e = pkgs.callPackage ./vm-test.nix { };
            };

            devShell = {
              enable = true;
              extraPackages = [
                self'.packages.update-appversion
              ];
            };
          };
        };
    };
}
