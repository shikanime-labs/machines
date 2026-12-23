{
  fetchFromGitHub,
  lib,
  stdenv,
}:

let
  version = lib.importJSON ./version.json;
in
stdenv.mkDerivation {
  inherit (version) version;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp --no-preserve=mode -r $src/hermes-mobile-app-connector/. $out/
    cp $src/LICENSE $out/LICENSE
    runHook postInstall
  '';

  meta = {
    description = "Hermes Mobile push notifications and paired mobile device capabilities plugin";
    license = lib.licenses.mit;
  };

  pname = "hermes-plugin-hermes-mobile-app-connector";
  src = fetchFromGitHub version;
}
