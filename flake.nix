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
          ...
        }:

        {
          _module.args.pkgs = import inputs.nixpkgs {
            inherit system;
            overlays = [ inputs.build-helm-chart.overlays.default ];
          };

          helmCharts = {
            charts.git-pages = {
              path = ./git-pages;
              release.tagPrefix = "v";
              appPackage = pkgs.git-pages;
              extraChecks.e2e = pkgs.callPackage ./vm-test.nix { };
            };

            devShell = {
              enable = true;
              extraPackages =
                let
                  update-appversion = pkgs.writeShellApplication {
                    name = "update-appversion";
                    runtimeInputs = [
                      pkgs.jq
                      pkgs.yq
                      pkgs.moreutils
                      pkgs.curl
                      pkgs.python3Packages.towncrier
                    ];
                    text = ''
                      chart="git-pages/Chart.yaml"

                      newVersionJson="$(curl -H 'accept: application/json' 'https://codeberg.org/api/v1/repos/git-pages/git-pages/releases?draft=false&pre-release=false&limit=1')"
                      newVersion="$(echo "$newVersionJson" | jq -r '.[0].tag_name' | cut -dv -f 2)"

                      yq -y ".appVersion = \"$newVersion\"" "$chart" | sponge "$chart"
                      echo "Updated chart to $newVersion"

                      if ! git diff --quiet || [[ -n "$(git ls-files --others --exclude-standard)" ]]; then
                        newVersion="$(nix eval --raw .#default.appVersion)"

                        towncrier create +.feature -c "Updated \`git-pages\` to $newVersion"

                        git add git-pages/ changelog.d/
                        git commit -m "feat: prepare for git-pages $newVersion"
                      fi
                    '';
                  };
                in
                [
                  update-appversion
                ];
            };
          };
        };
    };
}
