{
  callPackage,
  fetchFromGitHub,
  lib,
}:

let
  version = lib.importJSON ./version.json;
in
callPackage ../../modules/lib/build-hermes-agent-plugin.nix { } {
  inherit (version) version;
  name = "hermes-security";
  sourceRoot = "source/hermes-security";
  src = fetchFromGitHub version;
}
