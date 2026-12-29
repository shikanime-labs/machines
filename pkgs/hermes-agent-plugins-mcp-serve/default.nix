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
      description = "Hermes Agent plugin mcp-serve";
      entry-points."hermes_agent.plugins".mcp-serve = "hermes_agent_plugins_mcp_serve";
      name = "hermes-agent-plugins-mcp-serve";
    };
    tool.setuptools = {
      package-data."*" = [ "**/*" ];
      packages = [ "hermes_agent_plugins_mcp_serve" ];
    };
  };
  version = lib.importJSON ./version.json;
in
python3.pkgs.buildPythonPackage {
  inherit (version) version;
  build-system = [ python3.pkgs.setuptools ];
  pname = "hermes-agent-plugins-mcp-serve";
  # Hermes checks the minimum version of plugins installed as folders. Remove it,
  # so the plugin loads either way.
  postPatch = ''
    rm -rf tests
    sed -i '/requires_hermes/d' plugin.yaml
    mkdir hermes_agent_plugins_mcp_serve
    find . -mindepth 1 -maxdepth 1 ! -name hermes_agent_plugins_mcp_serve -exec mv -t hermes_agent_plugins_mcp_serve {} +
    cp ${pyproject} pyproject.toml
  '';
  pyproject = true;
  sourceRoot = "source/mcp-serve";
  src = fetchFromGitHub version;
}
