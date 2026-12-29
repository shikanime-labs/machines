{
  fetchFromGitHub,
  lib,
  python3,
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
      description = "Hermes Agent plugin memory-wiki";
      entry-points."hermes_agent.plugins".memory-wiki = "hermes_agent_plugins_memory_wiki";
      name = "hermes-agent-plugins-memory-wiki";
    };
    tool.setuptools = {
      package-data."*" = [ "**/*" ];
      packages = [ "hermes_agent_plugins_memory_wiki" ];
    };
  };
  version = lib.importJSON ./version.json;
in
python3.pkgs.buildPythonPackage {
  inherit (version) version;
  build-system = [ python3.pkgs.setuptools ];
  pname = "hermes-agent-plugins-memory-wiki";
  # Hermes reads the dashboard folder only from its plugins folder, so lay it out
  # the same way.
  postInstall = ''
    mkdir -p $out/share/hermes-agent/plugins/memory-wiki
    ln -s $out/${python3.sitePackages}/hermes_agent_plugins_memory_wiki/dashboard \
      $out/share/hermes-agent/plugins/memory-wiki/dashboard
  '';
  # Hermes checks the minimum version of plugins installed as folders. Remove it,
  # so the plugin loads either way.
  postPatch = ''
    rm -rf tests
    sed -i '/requires_hermes/d' plugin.yaml
    mkdir hermes_agent_plugins_memory_wiki
    find . -mindepth 1 -maxdepth 1 ! -name hermes_agent_plugins_memory_wiki -exec mv -t hermes_agent_plugins_memory_wiki {} +
    cp ${pyproject} pyproject.toml
  '';
  pyproject = true;
  sourceRoot = "source/memory-wiki";
  src = fetchFromGitHub version;
}
