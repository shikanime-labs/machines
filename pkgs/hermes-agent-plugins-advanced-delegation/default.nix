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
  module = "hermes_agent_plugins_advanced_delegation";
  name = "advanced-delegation";
  pname = "hermes-agent-plugins-advanced-delegation";
  sourceRoot = "source/advanced-delegation";
  src = fetchFromGitHub version;
}
