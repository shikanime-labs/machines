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
  name = "advanced-delegation";
  sourceRoot = "source/advanced-delegation";
  src = fetchFromGitHub version;
}
