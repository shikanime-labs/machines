{
  buildPythonPackage,
  fetchFromGitHub,
  formats,
  lib,
  setuptools,
}:

let
  pyproject = (formats.toml { }).generate "pyproject.toml" {
    project = {
      inherit (version) version;
      description = "Lazy senior dev mode for Hermes Agent";
      entry-points."hermes_agent.plugins".ponytail = "ponytail";
      name = "ponytail";
    };
    tool.setuptools = {
      package-data.ponytail = [ "skills/*/*.md" ];
      package-dir.ponytail = ".";
      packages = [ "ponytail" ];
    };
  };
  version = lib.importJSON ./version.json;
in
buildPythonPackage {
  inherit (version) version;
  build-system = [ setuptools ];
  pname = "ponytail";
  postPatch = ''
    cp ${pyproject} pyproject.toml
  '';
  pyproject = true;
  src = fetchFromGitHub version;
}
