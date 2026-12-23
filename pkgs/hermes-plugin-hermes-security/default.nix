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
    cp -r $src/hermes-security/. $out/
    runHook postInstall
  '';

  meta = {
    description = "Hermes Agent local repository security review plugin";
    license = lib.licenses.asl20;
  };

  pname = "hermes-plugin-hermes-security";
  src = fetchFromGitHub version;
}
