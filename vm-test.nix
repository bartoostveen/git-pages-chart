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

    with subtest("expired sites are removed by the CronJob"):
        install(
            "git-pages-ttl",
            3000,
            "--set expireSites.enabled=true "
            "--set gitPages.config.limits.allow-expiration=true",
        )

        kubectl = f"kubectl {kubeconfig}"

        # disable upload authorization
        server.succeed(f"{kubectl} set env deployment/git-pages-ttl PAGES_INSECURE=true")
        server.succeed(f"{kubectl} rollout status deployment/git-pages-ttl --timeout=2m")

        ip = server.succeed(
            f"{kubectl} get service git-pages-ttl -o jsonpath='{{.spec.clusterIP}}'"
        ).strip()
        get = f"curl -fsS -H 'Host: test.example' http://{ip}:3000/"

        server.succeed("echo hello > /tmp/index.html && tar -C /tmp -cf /tmp/site.tar index.html")
        server.wait_until_succeeds(
            "curl -fsS -X PUT -H 'Host: test.example' -H 'Content-Type: application/x-tar' "
            "-H \"Expires: $(date -u -d '+5 seconds' '+%a, %d %b %Y %H:%M:%S GMT')\" "
            f"--data-binary @/tmp/site.tar http://{ip}:3000/",
            timeout=timedelta(seconds=60),
        )
        server.succeed(f"{get} | grep -qx hello")

        server.sleep(timedelta(seconds=10))
        server.succeed(f"{kubectl} create job --from=cronjob/git-pages-ttl-expire expire-now")
        server.succeed(f"{kubectl} wait --for=condition=complete job/expire-now --timeout=2m")
        server.succeed(f"{kubectl} logs job/expire-now | grep 'expired at'")

        server.fail(f"{get} | grep -qx hello")
  '';

  meta.maintainers = with lib.maintainers; [
    bartoostveen
  ];
}
