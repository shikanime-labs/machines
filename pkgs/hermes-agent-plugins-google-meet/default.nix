{
  fetchFromGitHub,
  lib,
  mkHermesAgentPlugin,
  python,
}:

let
  # Hermes ships typing-extensions and refuses to build with a second copy.
  playwright = python.pkgs.playwright.override {
    pyee = python.pkgs.pyee.overridePythonAttrs {
      doCheck = false;
      dontCheckRuntimeDeps = true;
      propagatedBuildInputs = [ ];
      pythonImportsCheck = [ ];
    };
  };
  version = lib.importJSON ./version.json;
in
mkHermesAgentPlugin {
  inherit (version) version;
  dependencies = [ playwright ];
  name = "google-meet";
  pname = "hermes-agent-plugins-google-meet";
  sourceRoot = "source/google-meet";
  src = fetchFromGitHub version;
}
