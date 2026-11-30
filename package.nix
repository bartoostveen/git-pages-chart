{
  stdenv,
  kubernetes-helm,
  lib,
  version ? "unknown",
  appVersion ? "unknown",
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "git-pages-chart";
  name = "git-pages-chart-${finalAttrs.version}.tar.gz";

  inherit
    version
    appVersion
    ;

  src = ./.;

  nativeBuildInputs = [
    kubernetes-helm
  ];

  buildPhase = ''
    runHook preBuild
    helm lint git-pages --strict
    helm package git-pages
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    cp *.tgz $out
    runHook postInstall
  '';

  meta = {
    description = "git-pages Helm chart";
    homepage = "https://git.bartoostveen.nl/bart/git-pages-chart.git";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ bartoostveen ];
    platforms = lib.platforms.all;
  };
})
