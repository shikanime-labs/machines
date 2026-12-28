{
  buildPythonPackage,
  fetchFromGitHub,
  lib,
  python,
  setuptools,
  writers,
}:

let
  pyproject = writers.writeTOML "pyproject.toml" {
    build-system = {
      build-backend = "setuptools.build_meta";
      requires = [ "setuptools" ];
    };
    project = {
      inherit version;
      description = "Lean 4 proof discovery plugin for Hermes Agent";
      entry-points."hermes_agent.plugins".proof-finder = "hermes_agent_plugins_proof_finder";
      name = "hermes-agent-plugins-proof-finder";
    };
    tool.setuptools = {
      package-data."*" = [ "**/*" ];
      packages = [ "hermes_agent_plugins_proof_finder" ];
    };
  };
  source = lib.importJSON ./version.json;
  version = "0+${lib.substring 0 7 source.rev}";
in
buildPythonPackage {
  inherit version;
  build-system = [ setuptools ];
  pname = "hermes-agent-plugins-proof-finder";

  # Dashboard pages, laid out like the plugins folder of Hermes.
  postInstall = ''
    mkdir -p $out/share/hermes-agent/plugins/proof-finder
    ln -s $out/${python.sitePackages}/hermes_agent_plugins_proof_finder/dashboard \
      $out/share/hermes-agent/plugins/proof-finder/dashboard
  '';

  # Hermes reads the version check from plugin.yaml only for plugins installed
  # as directories. Remove it anyway, so the plugin loads either way.
  postPatch = ''
    rm -r tests
    mkdir hermes_agent_plugins_proof_finder
    find . -mindepth 1 -maxdepth 1 ! -name hermes_agent_plugins_proof_finder \
      -exec mv -t hermes_agent_plugins_proof_finder {} +
    sed -i '/^requires_hermes:/d' hermes_agent_plugins_proof_finder/plugin.yaml
    cp ${pyproject} pyproject.toml
  '';

  pyproject = true;
  src = fetchFromGitHub source;
}
