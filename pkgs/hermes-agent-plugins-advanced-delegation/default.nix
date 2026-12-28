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
  name = "advanced-delegation";
  pname = "hermes-agent-plugins-advanced-delegation";
  sourceRoot = "source/advanced-delegation";
  src = fetchFromGitHub version;
}
