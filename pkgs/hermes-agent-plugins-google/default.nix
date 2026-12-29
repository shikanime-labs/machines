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
  # Hermes recognizes a packaged model provider by this name in its source.
  postPatch = ''
    substituteInPlace __init__.py \
      --replace-fail 'from providers import register_provider' \
        'from providers import ProviderProfile, register_provider'
  '';
  module = "hermes_agent_plugins_google";
  name = "google";
  pname = "hermes-agent-plugins-google";
  sourceRoot = "source/google";
  src = fetchFromGitHub version;
}
