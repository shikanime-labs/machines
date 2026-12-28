{
  callPackage,
  fetchFromGitHub,
  lib,
}:

let
  version = lib.importJSON ./version.json;
in
callPackage ../../modules/lib/build-hermes-agent-plugin.nix { } {
  inherit (version) version;
  # The plugin has no Python code.
  postPatch = ''
    cp ${./register.py} __init__.py
  '';
  name = "obsidian";
  sourceRoot = "source/plugins/obsidian";
  src = fetchFromGitHub version;
}
