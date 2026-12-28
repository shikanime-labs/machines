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
  name = "mcp-serve";
  sourceRoot = "source/mcp-serve";
  src = fetchFromGitHub version;
}
