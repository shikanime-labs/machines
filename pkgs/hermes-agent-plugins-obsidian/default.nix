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
  # The plugin has no Python code.
  postPatch = ''
    cp ${./register.py} __init__.py
  '';
  name = "obsidian";
  pname = "hermes-agent-plugins-obsidian";
  sourceRoot = "source/plugins/obsidian";
  src = fetchFromGitHub version;
}
