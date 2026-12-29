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
  module = "hermes_agent_plugins_memory_wiki";
  name = "memory-wiki";
  pname = "hermes-agent-plugins-memory-wiki";
  sourceRoot = "source/memory-wiki";
  src = fetchFromGitHub version;
}
