{
  callPackage,
  fetchFromGitHub,
  lib,
}:

let
  version = lib.importJSON ./version.json;
in
callPackage ../build-hermes-agent-plugin { } {
  inherit (version) version;
  # The plugin has no Python code.
  postPatch = ''
    cp ${./register.py} __init__.py
  '';
  name = "rea";
  sourceRoot = "source/rea";
  src = fetchFromGitHub version;
}
