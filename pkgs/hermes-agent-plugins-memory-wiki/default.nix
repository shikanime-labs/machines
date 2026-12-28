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
  name = "memory-wiki";
  pname = "hermes-agent-plugins-memory-wiki";
  sourceRoot = "source/memory-wiki";
  src = fetchFromGitHub version;
}
