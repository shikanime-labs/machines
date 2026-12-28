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
  name = "mcp-serve";
  sourceRoot = "source/mcp-serve";
  src = fetchFromGitHub version;
}
