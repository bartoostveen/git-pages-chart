{
  description = "Helm chart for git-pages";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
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
        inputs.treefmt-nix.flakeModule
      ];

      perSystem =
        {
          self',
          pkgs,
          lib,
          system,
          ...
        }:

        let
          inherit (lib)
            getExe
            trim
            ;

          version =
            pkgs.runCommand "git-pages-chart-version" { } ''
              ${getExe pkgs.yq} -r '.version' ${./git-pages/Chart.yaml} > $out
            ''
            |> builtins.readFile
            |> trim;

          appVersion =
            pkgs.runCommand "git-pages-app-version" { } ''
              ${getExe pkgs.yq} -r '.appVersion' ${./git-pages/Chart.yaml} > $out
            ''
            |> builtins.readFile
            |> trim;
        in
        {
          _module.args.pkgs = import inputs.nixpkgs {
            inherit system;
          };

          treefmt = {
            programs.nixfmt.enable = true;
            programs.statix.enable = true;
            programs.deadnix.enable = true;
            programs.shellcheck.enable = true;
            programs.prettier = {
              enable = true;
              excludes = [
                "*.yaml"
                "CHANGELOG.md"
              ];
            };
            programs.yamlfmt = {
              enable = true;
              includes = [ "**/*/values.yaml" ];
            };
            settings.formatter.markdownlint = {
              command = pkgs.markdownlint-cli2;
              options = [ "--fix" ];
              includes = [ "*.md" ];
              excludes = [
                "CHANGELOG.md"
                "changelog.d/**"
              ];
            };
          };

          devShells.default = pkgs.mkShell {
            packages = with pkgs; [
              kubectl
              kustomize
              kubernetes-helm
              python314Packages.towncrier
              self'.packages.tag-release
              self'.packages.update-appversion
            ];
          };

          checks = {
            inherit (self'.packages) chart;
            render = pkgs.runCommand "rendered-chart" { } ''
              ${getExe pkgs.kubernetes-helm} install --dry-run=client --debug test-release ${./git-pages} > $out
            '';
            e2e = pkgs.callPackage ./vm-test.nix { };
            version =
              let
                compared = builtins.compareVersions pkgs.git-pages.version appVersion;
              in
              if compared == 1 then
                throw "git-pages version in nixpkgs is newer than the app version!"
              else if compared == -1 then
                builtins.warn "git-pages version in nixpkgs is older than the app version" self'.checks.e2e
              else
                self'.checks.e2e;
          };

          packages = {
            default = pkgs.callPackage ./package.nix {
              inherit
                version
                appVersion
                ;
            };
            chart = self'.packages.default;

            towncrier-build = pkgs.writeShellApplication {
              name = "towncrier-build";
              runtimeInputs = [ pkgs.python314Packages.towncrier ];
              text = ''
                version=$(nix eval --raw .#default.version)
                towncrier build --version "$version" --yes --date "$(date +%Y-%m-%d)" "$@"
              '';
            };
            get-changelog = pkgs.writeShellApplication {
              name = "get-changelog";
              runtimeInputs = [
                pkgs.coreutils
                pkgs.git
              ];
              text = ''
                git diff HEAD~ HEAD -- CHANGELOG.md | grep '^[+]' | sed 's/^+//' | tail -n +3
              '';
            };
            tag-release = pkgs.writeShellApplication {
              name = "tag-release";
              runtimeInputs = [
                pkgs.git
                self'.packages.towncrier-build
              ];
              text = ''
                towncrier-build
                version=$(nix eval --raw .#default.version)
                git add .
                git commit -m "chore: Release $version"
                git tag "v$version" -m "Release $version" "$@"
                git show
              '';
            };
            update-appversion = pkgs.writeShellApplication {
              name = "update-appversion";
              runtimeInputs = [
                pkgs.jq
                pkgs.yq
                pkgs.moreutils
                pkgs.curl
                pkgs.python314Packages.towncrier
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
          };
        };
    };
}
