{
  buildPythonPackage,
  fetchFromGitHub,
  lib,
  playwright,
  python,
  setuptools,
  writers,
}:

let
  # Entry point name to module name.
  plugins = lib.genAttrs [
    "advanced-delegation"
    "google"
    "google-meet"
    "hermes-mobile-app-connector"
    "hermes-security"
    "mcp-serve"
    "memory-wiki"
    "rea"
  ] (name: "hermes_agent_plugins_official.${lib.replaceStrings [ "-" ] [ "_" ] name}");
  pyproject = writers.writeTOML "pyproject.toml" {
    build-system = {
      build-backend = "setuptools.build_meta";
      requires = [ "setuptools" ];
    };
    project = {
      inherit version;
      dependencies = [ "playwright" ];
      description = "Official plugins for Hermes Agent";
      entry-points."hermes_agent.plugins" = plugins;
      name = "hermes-agent-plugins-official";
    };
    tool.setuptools = {
      package-data."*" = [ "**/*" ];
      packages = [ "hermes_agent_plugins_official" ] ++ lib.attrValues plugins;
    };
  };
  source = lib.importJSON ./version.json;
  version = "0+${lib.substring 0 7 source.rev}";
in
buildPythonPackage {
  inherit version;
  build-system = [ setuptools ];
  dependencies = [ playwright ];
  pname = "hermes-agent-plugins-official";

  # Dashboard pages, laid out like the plugins folder of Hermes.
  postInstall = ''
    for dashboard in $out/${python.sitePackages}/hermes_agent_plugins_official/*/dashboard; do
      name=$(basename $(dirname $dashboard))
      mkdir -p $out/share/hermes-agent/plugins/''${name//_/-}
      ln -s $dashboard $out/share/hermes-agent/plugins/''${name//_/-}/dashboard
    done
  '';

  # Hermes reads the version check from plugin.yaml only for plugins installed
  # as directories. Remove it anyway, so the plugins load either way.
  postPatch = ''
    mkdir hermes_agent_plugins_official
    touch hermes_agent_plugins_official/__init__.py
    ${lib.concatStrings (
      lib.mapAttrsToList (name: module: ''
        mv ${name} ${lib.replaceStrings [ "." ] [ "/" ] module}
      '') plugins
    )}
    rm -r hermes_agent_plugins_official/*/tests
    sed -i -E '/^ *"?requires_hermes"?:/d' hermes_agent_plugins_official/*/plugin.yaml
    cp ${./rea.py} hermes_agent_plugins_official/rea/__init__.py
    cp ${pyproject} pyproject.toml

    # Hermes recognizes a packaged model provider by this name in its source.
    substituteInPlace hermes_agent_plugins_official/google/__init__.py \
      --replace-fail 'from providers import register_provider' \
        'from providers import ProviderProfile, register_provider'

    # Hermes imports every packaged plugin while it looks for model providers.
    # That is too early for the gateway modules this one needs.
    connector=hermes_agent_plugins_official/hermes_mobile_app_connector/__init__.py
    sed -i '/^from \./d' $connector
    substituteInPlace $connector --replace-fail \
      '    note_installed_legacy_plugins()' \
      '    from .device import register as _register_device
        from .legacy import note_installed_legacy_plugins, standing_aside_for_legacy_push
        from .push import register as _register_push

        note_installed_legacy_plugins()'
  '';

  pyproject = true;
  src = fetchFromGitHub source;
}
