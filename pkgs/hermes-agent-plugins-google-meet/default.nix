{ buildHermesOfficialPlugin, python }:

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
in
buildHermesOfficialPlugin {
  dependencies = [ playwright ];
  name = "google-meet";
  version = "0.5.1";
}
