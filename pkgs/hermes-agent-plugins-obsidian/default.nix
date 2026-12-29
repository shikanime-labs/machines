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
      description = "Hermes Agent plugin obsidian";
      entry-points."hermes_agent.plugins".obsidian = "hermes_agent_plugins_obsidian";
      name = "hermes-agent-plugins-obsidian";
    };
    tool.setuptools = {
      package-data."*" = [ "**/*" ];
      packages = [ "hermes_agent_plugins_obsidian" ];
    };
  };
  version = lib.importJSON ./version.json;
in
python3.pkgs.buildPythonPackage {
  inherit (version) version;
  build-system = [ python3.pkgs.setuptools ];
  pname = "hermes-agent-plugins-obsidian";
  # The plugin has no Python code.
  postPatch = ''
    cp ${./register.py} __init__.py
    mkdir hermes_agent_plugins_obsidian
    find . -mindepth 1 -maxdepth 1 ! -name hermes_agent_plugins_obsidian -exec mv -t hermes_agent_plugins_obsidian {} +
    cp ${pyproject} pyproject.toml
  '';
  pyproject = true;
  sourceRoot = "source/plugins/obsidian";
  src = fetchFromGitHub version;
}
