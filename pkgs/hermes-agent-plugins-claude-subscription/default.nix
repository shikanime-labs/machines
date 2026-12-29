{
  fetchFromGitHub,
  lib,
  python,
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
      description = "Hermes Agent plugin claude-subscription-directsdk-experimental";
      entry-points."hermes_agent.plugins".claude-subscription-directsdk-experimental =
        "hermes_agent_plugins_claude_subscription";
      name = "hermes-agent-plugins-claude-subscription";
    };
    tool.setuptools = {
      package-data."*" = [ "**/*" ];
      packages = [ "hermes_agent_plugins_claude_subscription" ];
    };
  };
  version = lib.importJSON ./version.json;
in
python.pkgs.buildPythonPackage {
  inherit (version) version;
  build-system = [ python.pkgs.setuptools ];
  pname = "hermes-agent-plugins-claude-subscription";
  postPatch = ''
    rm -rf tests
    sed -i '/requires_hermes/d' plugin.yaml
    mkdir hermes_agent_plugins_claude_subscription
    find . -mindepth 1 -maxdepth 1 ! -name hermes_agent_plugins_claude_subscription -exec mv -t hermes_agent_plugins_claude_subscription {} +
    cp ${pyproject} pyproject.toml
  '';
  pyproject = true;
  sourceRoot = "source/claude-subscription-directsdk";
  src = fetchFromGitHub version;
}
