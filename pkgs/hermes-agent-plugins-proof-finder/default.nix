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
  name = "proof-finder";
  src = fetchFromGitHub version;
}
