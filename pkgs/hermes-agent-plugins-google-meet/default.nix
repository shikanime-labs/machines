{
  fetchFromGitHub,
  lib,
  python3,
  writers,
}:

let
  # Hermes ships typing-extensions and refuses to build with a second copy.
  playwright = python3.pkgs.playwright.override {
    pyee = python3.pkgs.pyee.overridePythonAttrs {
      doCheck = false;
      dontCheckRuntimeDeps = true;
      propagatedBuildInputs = [ ];
      pythonImportsCheck = [ ];
    };
  };
  pyproject = writers.writeTOML "pyproject.toml" {
    build-system = {
      build-backend = "setuptools.build_meta";
      requires = [ "setuptools" ];
    };
    project = {
      inherit (version) version;
      description = "Hermes Agent plugin google-meet";
      entry-points."hermes_agent.plugins".google-meet = "hermes_agent_plugins_google_meet";
      name = "hermes-agent-plugins-google-meet";
    };
    tool.setuptools = {
      package-data."*" = [ "**/*" ];
      packages = [ "hermes_agent_plugins_google_meet" ];
    };
  };
  version = lib.importJSON ./version.json;
in
python3.pkgs.buildPythonPackage {
  inherit (version) version;
  build-system = [ python3.pkgs.setuptools ];
  dependencies = [ playwright ];
  pname = "hermes-agent-plugins-google-meet";
  # Hermes checks the minimum version of plugins installed as folders. Remove it,
  # so the plugin loads either way.
  postPatch = ''
    rm -rf tests
    sed -i '/requires_hermes/d' plugin.yaml
    mkdir hermes_agent_plugins_google_meet
    find . -mindepth 1 -maxdepth 1 ! -name hermes_agent_plugins_google_meet -exec mv -t hermes_agent_plugins_google_meet {} +
    cp ${pyproject} pyproject.toml
  '';
  pyproject = true;
  sourceRoot = "source/google-meet";
  src = fetchFromGitHub version;
}
