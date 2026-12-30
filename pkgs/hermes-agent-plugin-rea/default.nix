{
  fetchFromGitHub,
  lib,
  makeWrapper,
  nodejs,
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
      description = "Hermes Agent plugin rea";
      entry-points."hermes_agent.plugins".rea = "hermes_agent_plugins_rea";
      name = "hermes-agent-plugin-rea";
    };
    tool.setuptools = {
      package-data."*" = [ "**/*" ];
      packages = [ "hermes_agent_plugins_rea" ];
    };
  };
  version = lib.importJSON ./version.json;
in
python.pkgs.buildPythonPackage {
  inherit (version) version;
  build-system = [ python.pkgs.setuptools ];
  nativeBuildInputs = [ makeWrapper ];
  pname = "hermes-agent-plugin-rea";
  postInstall = ''
    makeWrapper ${lib.getExe' nodejs "npx"} \
      $out/${python.sitePackages}/hermes_agent_plugins_rea/npx \
      --prefix PATH : ${lib.makeBinPath [ nodejs ]}
  '';
  # The plugin has no Python code.
  postPatch = ''
    cp ${./register.py} __init__.py
    rm -rf tests
    # For a plain npx, Hermes downloads its own Node, which can't run in our image.
    # Its plugin loader refuses absolute paths, so postInstall adds a wrapper.
    substituteInPlace mcp.json --replace-fail '"npx"' '"./npx"'
    mkdir hermes_agent_plugins_rea
    find . -mindepth 1 -maxdepth 1 ! -name hermes_agent_plugins_rea -exec mv -t hermes_agent_plugins_rea {} +
    cp ${pyproject} pyproject.toml
  '';
  pyproject = true;
  sourceRoot = "source/rea";
  src = fetchFromGitHub version;
}
