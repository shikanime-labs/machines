{
  fetchFromGitHub,
  lib,
  python,
  python3,
  writers,
}:

let
  mathPython = python3.withPackages (ps: [
    ps.mpmath
    ps.numpy
    ps.scipy
    ps.sympy
    ps.z3-solver
  ]);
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
python.pkgs.buildPythonPackage {
  inherit (version) version;
  build-system = [ python.pkgs.setuptools ];
  pname = "hermes-agent-plugins-proof-finder";
  # Hermes reads the dashboard folder only from its plugins folder, so lay it out
  # the same way.
  postInstall = ''
    mkdir -p $out/share/hermes-agent/plugins/proof-finder
    ln -s $out/${python.sitePackages}/hermes_agent_plugins_proof_finder/dashboard \
      $out/share/hermes-agent/plugins/proof-finder/dashboard
  '';
  # Hermes checks the minimum version of plugins installed as folders. Remove it,
  # so the plugin loads either way.
  postPatch = ''
    rm -rf tests
    sed -i '/requires_hermes/d' plugin.yaml
    substituteInPlace lean_project.py --replace-fail 'python3 - ' '${mathPython}/bin/python3 - '
    substituteInPlace runner.py \
      --replace-fail '$(command -v python3 || command -v python)' '${mathPython}/bin/python3' \
      --replace-fail 'python3 - ' '${mathPython}/bin/python3 - '
    mkdir hermes_agent_plugins_proof_finder
    find . -mindepth 1 -maxdepth 1 ! -name hermes_agent_plugins_proof_finder -exec mv -t hermes_agent_plugins_proof_finder {} +
    cp ${pyproject} pyproject.toml
  '';
  pyproject = true;
  src = fetchFromGitHub version;
}
