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
  module = "hermes_agent_plugins_hermes_security";
  name = "hermes-security";
  pname = "hermes-agent-plugins-hermes-security";
  sourceRoot = "source/hermes-security";
  src = fetchFromGitHub version;
}
