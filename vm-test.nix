{
  testers,
  lib,
  dockerTools,
  buildEnv,
  git-pages,
  caddy,
}:

let
  mkImage =
    name: package: cmd:
    dockerTools.buildImage {
      inherit name;
      tag = "test";
      copyToRoot = buildEnv {
        name = "image-root";
        paths = [
          package
          dockerTools.caCertificates
        ];
        pathsToLink = [
          "/bin"
          "/etc"
        ];
      };
      extraCommands = "mkdir -m 1777 tmp";
      config.Cmd = cmd;
    };

  gitPagesImage = mkImage "codeberg.org/git-pages/git-pages" git-pages [ "/bin/git-pages" ];
  caddyImage = mkImage "caddy" caddy [
    "/bin/caddy"
    "run"
    "--config"
    "/etc/caddy/Caddyfile"
    "--adapter"
    "caddyfile"
  ];
in
testers.runNixOSTest {
  name = "git-pages-helm";

  nodes.server =
    { pkgs, config, ... }:

    {
      virtualisation = {
        memorySize = 4096;
        diskSize = 8192;
      };

      networking.enableIPv6 = false;
      services.k3s = {
        enable = true;
        role = "server";
        extraFlags = [
          "--disable=traefik"
          "--flannel-backend=vxlan"
        ];
        images = [
          config.services.k3s.package.airgap-images
          gitPagesImage
          caddyImage
        ];
      };

      environment.systemPackages = [
        pkgs.kubernetes-helm
        pkgs.kubectl
        pkgs.curl
      ];
    };

  testScript = ''
    from datetime import timedelta

    start_all()

    kubeconfig = "--kubeconfig=/etc/rancher/k3s/k3s.yaml"

    def install(release, port, extra=""):
        server.succeed(
            f"helm {kubeconfig} install {release} ${./git-pages} "
            f"--set image.tag=test --set caddy.image.tag=test {extra} "
            "--wait --timeout 5m"
        )
        ip = server.succeed(
            f"kubectl {kubeconfig} get service {release} -o jsonpath='{{.spec.clusterIP}}'"
        ).strip()

        # Any HTTP response will do as no site has been published yet
        server.wait_until_succeeds(
            f"curl -sS -o /dev/null http://{ip}:{port}/",
            timeout=timedelta(seconds=60),
        )

    server.wait_for_unit("k3s.service")
    server.wait_until_succeeds("test -f /run/flannel/subnet.env")
    server.wait_until_succeeds(f"kubectl {kubeconfig} get nodes | grep -qw Ready")

    with subtest("chart starts and serves HTTP"):
        install("git-pages-release", 3000)

    with subtest("chart starts and serves HTTP through Caddy"):
        install("git-pages-caddy-release", 80, "--set caddy.enabled=true")
  '';

  meta.maintainers = with lib.maintainers; [
    bartoostveen
  ];
}
