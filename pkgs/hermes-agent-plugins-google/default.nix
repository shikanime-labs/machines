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
  # Hermes recognizes a packaged model provider by this name in its source.
  postPatch = ''
    substituteInPlace __init__.py \
      --replace-fail 'from providers import register_provider' \
        'from providers import ProviderProfile, register_provider'
  '';
  name = "google";
  sourceRoot = "source/google";
  src = fetchFromGitHub version;
}
