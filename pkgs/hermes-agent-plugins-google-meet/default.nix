{
  callPackage,
  fetchFromGitHub,
  lib,
  playwright,
}:

let
  version = lib.importJSON ./version.json;
in
callPackage ../build-hermes-agent-plugin { } {
  inherit (version) version;
  dependencies = [ playwright ];
  name = "google-meet";
  sourceRoot = "source/google-meet";
  src = fetchFromGitHub version;
}
