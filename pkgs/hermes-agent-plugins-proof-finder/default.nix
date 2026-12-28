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
  name = "proof-finder";
  pname = "hermes-agent-plugins-proof-finder";
  src = fetchFromGitHub version;
}
