{
  fetchFromGitHub,
  lib,
  mkHermesAgentPlugin,
}:

let
  version = lib.importJSON ./version.json;
in
mkHermesAgentPlugin {
  inherit (version) version;
  name = "mcp-serve";
  pname = "hermes-agent-plugins-mcp-serve";
  sourceRoot = "source/mcp-serve";
  src = fetchFromGitHub version;
}
