{
  callPackage,
  fetchFromGitHub,
  lib,
  python3,
}:

let
  hermesLib = callPackage ../../modules/lib/hermes.nix { inherit python3; };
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
hermesLib.buildHermesAgentPlugin {
  inherit (version) version;
  dependencies = [ playwright ];
  module = "hermes_agent_plugins_google_meet";
  name = "google-meet";
  pname = "hermes-agent-plugins-google-meet";
  sourceRoot = "source/google-meet";
  src = fetchFromGitHub version;
}
