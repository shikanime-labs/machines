{
  fetchFromGitHub,
  lib,
  mkHermesAgentPlugin,
  python3,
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
