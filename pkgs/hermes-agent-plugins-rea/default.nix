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
  # The plugin has no Python code.
  postPatch = ''
    cp ${./register.py} __init__.py
  '';
  module = "hermes_agent_plugins_rea";
  name = "rea";
  pname = "hermes-agent-plugins-rea";
  sourceRoot = "source/rea";
  src = fetchFromGitHub version;
}
