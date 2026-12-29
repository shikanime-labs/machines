{
  callPackage,
  fetchFromGitHub,
  lib,
  python3,
}:

let
  hermesLib = callPackage ../../modules/lib/hermes.nix { inherit python3; };
  version = lib.importJSON ./version.json;
in
hermesLib.buildHermesAgentPlugin {
  inherit (version) version;
  module = "hermes_agent_plugins_mcp_serve";
  name = "mcp-serve";
  pname = "hermes-agent-plugins-mcp-serve";
  sourceRoot = "source/mcp-serve";
  src = fetchFromGitHub version;
}
