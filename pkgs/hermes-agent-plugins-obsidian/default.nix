{
  buildPythonPackage,
  fetchFromGitHub,
  lib,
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
      description = "Obsidian plugin for Hermes Agent";
      entry-points."hermes_agent.plugins".obsidian = "hermes_agent_plugins_obsidian";
      name = "hermes-agent-plugins-obsidian";
    };
    tool.setuptools = {
      package-data."*" = [ "**/*" ];
      packages = [ "hermes_agent_plugins_obsidian" ];
    };
  };
  source = lib.importJSON ./version.json;
  version = "0+${lib.substring 0 7 source.rev}";
in
buildPythonPackage {
  inherit version;
  build-system = [ setuptools ];
  pname = "hermes-agent-plugins-obsidian";

  # The plugin has no Python code, only skills.
  postPatch = ''
    mv plugins/obsidian hermes_agent_plugins_obsidian
    cp ${./register.py} hermes_agent_plugins_obsidian/__init__.py
    cp ${pyproject} pyproject.toml
  '';

  pyproject = true;
  src = fetchFromGitHub source;
}
