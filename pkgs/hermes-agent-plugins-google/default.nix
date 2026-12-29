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
      description = "Hermes Agent plugin google";
      entry-points."hermes_agent.plugins".google = "hermes_agent_plugins_google";
      name = "hermes-agent-plugins-google";
    };
    tool.setuptools = {
      package-data."*" = [ "**/*" ];
      packages = [ "hermes_agent_plugins_google" ];
    };
  };
  version = lib.importJSON ./version.json;
in
python3.pkgs.buildPythonPackage {
  inherit (version) version;
  build-system = [ python3.pkgs.setuptools ];
  pname = "hermes-agent-plugins-google";
  # Hermes recognizes a packaged model provider by this name in its source.
  #
  # Hermes checks the minimum version of plugins installed as folders. Remove it,
  # so the plugin loads either way.
  postPatch = ''
    substituteInPlace __init__.py \
      --replace-fail 'from providers import register_provider' \
        'from providers import ProviderProfile, register_provider'
    rm -rf tests
    sed -i '/requires_hermes/d' plugin.yaml
    mkdir hermes_agent_plugins_google
    find . -mindepth 1 -maxdepth 1 ! -name hermes_agent_plugins_google -exec mv -t hermes_agent_plugins_google {} +
    cp ${pyproject} pyproject.toml
  '';
  pyproject = true;
  sourceRoot = "source/google";
  src = fetchFromGitHub version;
}
