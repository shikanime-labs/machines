{ playwright, pyee }:

# Hermes ships typing-extensions and refuses to build with a second copy.
playwright.override {
  pyee = pyee.overridePythonAttrs {
    doCheck = false;
    dontCheckRuntimeDeps = true;
    propagatedBuildInputs = [ ];
    pythonImportsCheck = [ ];
  };
}
