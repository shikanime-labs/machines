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
  name = "hermes-security";
  sourceRoot = "source/hermes-security";
  src = fetchFromGitHub version;
}
