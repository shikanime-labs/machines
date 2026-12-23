{
  buildPythonPackage,
  fetchFromGitHub,
  lib,
  setuptools,
}:

let
  version = lib.importJSON ./version.json;
in
buildPythonPackage {
  inherit (version) version;
  build-system = [ setuptools ];
  dontCheckRuntimeDeps = true;
  pname = "honcho-ai";
  pyproject = true;
  sourceRoot = "source/sdks/python";
  src = fetchFromGitHub version;
}
