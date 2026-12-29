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
hermesLib.mkHermesAgentPlugin {
  inherit (version) version;
  name = "memory-wiki";
  pname = "hermes-agent-plugins-memory-wiki";
  sourceRoot = "source/memory-wiki";
  src = fetchFromGitHub version;
}
