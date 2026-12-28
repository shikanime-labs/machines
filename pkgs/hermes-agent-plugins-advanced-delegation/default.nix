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
  name = "advanced-delegation";
  sourceRoot = "source/advanced-delegation";
  src = fetchFromGitHub version;
}
