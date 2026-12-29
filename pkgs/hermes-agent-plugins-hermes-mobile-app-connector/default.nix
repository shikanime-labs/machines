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
  # Hermes imports every packaged plugin while it looks for model providers. That
  # is too early for the gateway modules this one needs.
  postPatch = ''
    sed -i '/^from \./d' __init__.py
    substituteInPlace __init__.py --replace-fail \
      '    note_installed_legacy_plugins()' \
      '    from .device import register as _register_device
        from .legacy import note_installed_legacy_plugins, standing_aside_for_legacy_push
        from .push import register as _register_push

        note_installed_legacy_plugins()'
  '';
  module = "hermes_agent_plugins_hermes_mobile_app_connector";
  name = "hermes-mobile-app-connector";
  pname = "hermes-agent-plugins-hermes-mobile-app-connector";
  sourceRoot = "source/hermes-mobile-app-connector";
  src = fetchFromGitHub version;
}
