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
  name = "memory-wiki";
  sourceRoot = "source/memory-wiki";
  src = fetchFromGitHub version;
}
