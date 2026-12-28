{
  buildHermesPlugin,
  fetchFromGitHub,
  lib,
}:

let
  version = lib.importJSON ./version.json;
in
buildHermesPlugin {
  inherit (version) version;
  name = "proof-finder";
  src = fetchFromGitHub version;
}
