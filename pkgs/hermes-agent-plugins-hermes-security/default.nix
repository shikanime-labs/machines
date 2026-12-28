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
  name = "hermes-security";
  pname = "hermes-agent-plugins-hermes-security";
  sourceRoot = "source/hermes-security";
  src = fetchFromGitHub version;
}
