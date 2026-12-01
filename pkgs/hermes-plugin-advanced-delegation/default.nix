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
  pname = "hermes-plugin-advanced-delegation";

  src = fetchFromGitHub version;

  installPhase = ''
    runHook preInstall
    cp -r $src/advanced-delegation/. $out/
    runHook postInstall
  '';

  dontBuild = true;

  meta = {
    description = "Hermes Agent model and profile delegation routes plugin";
    license = lib.licenses.mit;
  };
}
