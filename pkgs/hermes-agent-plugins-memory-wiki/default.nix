{
  callPackage,
  fetchFromGitHub,
  lib,
}:

let
  version = lib.importJSON ./version.json;
in
callPackage ../build-hermes-agent-plugin { } {
  inherit (version) version;
  name = "memory-wiki";
  sourceRoot = "source/memory-wiki";
  src = fetchFromGitHub version;
}
