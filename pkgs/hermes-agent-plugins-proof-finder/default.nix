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
      description = "Hermes Agent plugin proof-finder";
      entry-points."hermes_agent.plugins".proof-finder = "hermes_agent_plugins_proof_finder";
      name = "hermes-agent-plugins-proof-finder";
    };
    tool.setuptools = {
      package-data."*" = [ "**/*" ];
      packages = [ "hermes_agent_plugins_proof_finder" ];
    };
  };
  version = lib.importJSON ./version.json;
in
python3.pkgs.buildPythonPackage {
  inherit (version) version;
  build-system = [ python3.pkgs.setuptools ];
  pname = "hermes-agent-plugins-proof-finder";
  # Hermes reads the dashboard folder only from its plugins folder, so lay it out
  # the same way.
  postInstall = ''
    mkdir -p $out/share/hermes-agent/plugins/proof-finder
    ln -s $out/${python3.sitePackages}/hermes_agent_plugins_proof_finder/dashboard \
      $out/share/hermes-agent/plugins/proof-finder/dashboard
  '';
  # Hermes checks the minimum version of plugins installed as folders. Remove it,
  # so the plugin loads either way.
  postPatch = ''
    rm -rf tests
    sed -i '/requires_hermes/d' plugin.yaml
    mkdir hermes_agent_plugins_proof_finder
    find . -mindepth 1 -maxdepth 1 ! -name hermes_agent_plugins_proof_finder -exec mv -t hermes_agent_plugins_proof_finder {} +
    cp ${pyproject} pyproject.toml
  '';
  pyproject = true;
  src = fetchFromGitHub version;
}
