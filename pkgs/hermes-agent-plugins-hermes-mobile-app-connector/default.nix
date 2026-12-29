{
  fetchFromGitHub,
  lib,
  python3,
  writers,
}:

let
  pyproject = writers.writeTOML "pyproject.toml" {
    build-system = {
      build-backend = "setuptools.build_meta";
      requires = [ "setuptools" ];
    };
    project = {
      inherit (version) version;
      description = "Hermes Agent plugin hermes-mobile-app-connector";
      entry-points."hermes_agent.plugins".hermes-mobile-app-connector =
        "hermes_agent_plugins_hermes_mobile_app_connector";
      name = "hermes-agent-plugins-hermes-mobile-app-connector";
    };
    tool.setuptools = {
      package-data."*" = [ "**/*" ];
      packages = [ "hermes_agent_plugins_hermes_mobile_app_connector" ];
    };
  };
  version = lib.importJSON ./version.json;
in
python3.pkgs.buildPythonPackage {
  inherit (version) version;
  build-system = [ python3.pkgs.setuptools ];
  pname = "hermes-agent-plugins-hermes-mobile-app-connector";
  # Hermes reads the dashboard folder only from its plugins folder, so lay it out
  # the same way.
  postInstall = ''
    mkdir -p $out/share/hermes-agent/plugins/hermes-mobile-app-connector
    ln -s $out/${python3.sitePackages}/hermes_agent_plugins_hermes_mobile_app_connector/dashboard \
      $out/share/hermes-agent/plugins/hermes-mobile-app-connector/dashboard
  '';
  # Hermes imports every packaged plugin while it looks for model providers. That
  # is too early for the gateway modules this one needs.
  #
  # Hermes checks the minimum version of plugins installed as folders. Remove it,
  # so the plugin loads either way.
  postPatch = ''
    sed -i '/^from \./d' __init__.py
    substituteInPlace __init__.py --replace-fail \
      '    note_installed_legacy_plugins()' \
      '    from .device import register as _register_device
        from .legacy import note_installed_legacy_plugins, standing_aside_for_legacy_push
        from .push import register as _register_push

        note_installed_legacy_plugins()'
    rm -rf tests
    sed -i '/requires_hermes/d' plugin.yaml
    mkdir hermes_agent_plugins_hermes_mobile_app_connector
    find . -mindepth 1 -maxdepth 1 ! -name hermes_agent_plugins_hermes_mobile_app_connector -exec mv -t hermes_agent_plugins_hermes_mobile_app_connector {} +
    cp ${pyproject} pyproject.toml
  '';
  pyproject = true;
  sourceRoot = "source/hermes-mobile-app-connector";
  src = fetchFromGitHub version;
}
