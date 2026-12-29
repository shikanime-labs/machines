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
      description = "Hermes Agent plugin rea";
      entry-points."hermes_agent.plugins".rea = "hermes_agent_plugins_rea";
      name = "hermes-agent-plugins-rea";
    };
    tool.setuptools = {
      package-data."*" = [ "**/*" ];
      packages = [ "hermes_agent_plugins_rea" ];
    };
  };
  version = lib.importJSON ./version.json;
in
python3.pkgs.buildPythonPackage {
  inherit (version) version;
  build-system = [ python3.pkgs.setuptools ];
  pname = "hermes-agent-plugins-rea";
  # The plugin has no Python code.
  postPatch = ''
    cp ${./register.py} __init__.py
    rm -rf tests
    mkdir hermes_agent_plugins_rea
    find . -mindepth 1 -maxdepth 1 ! -name hermes_agent_plugins_rea -exec mv -t hermes_agent_plugins_rea {} +
    cp ${pyproject} pyproject.toml
  '';
  pyproject = true;
  sourceRoot = "source/rea";
  src = fetchFromGitHub version;
}
