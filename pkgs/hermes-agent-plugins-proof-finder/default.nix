{
  buildHermesAgentPlugin,
  fetchFromGitHub,
  lib,
}:

let
  version = lib.importJSON ./version.json;
in
buildHermesAgentPlugin {
  inherit (version) version;
  name = "proof-finder";
  src = fetchFromGitHub version;
}
