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
  module = "hermes_agent_plugins_obsidian";
  name = "obsidian";
  pname = "hermes-agent-plugins-obsidian";
  sourceRoot = "source/plugins/obsidian";
  src = fetchFromGitHub version;
}
