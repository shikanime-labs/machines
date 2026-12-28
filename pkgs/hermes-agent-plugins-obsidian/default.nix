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
  # The plugin has no Python code.
  postPatch = ''
    cp ${./register.py} __init__.py
  '';
  name = "obsidian";
  sourceRoot = "source/plugins/obsidian";
  src = fetchFromGitHub version;
}
