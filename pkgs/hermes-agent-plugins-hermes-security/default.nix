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
      description = "Hermes Agent plugin hermes-security";
      entry-points."hermes_agent.plugins".hermes-security = "hermes_agent_plugins_hermes_security";
      name = "hermes-agent-plugins-hermes-security";
    };
    tool.setuptools = {
      package-data."*" = [ "**/*" ];
      packages = [ "hermes_agent_plugins_hermes_security" ];
    };
  };
  version = lib.importJSON ./version.json;
in
python3.pkgs.buildPythonPackage {
  inherit (version) version;
  build-system = [ python3.pkgs.setuptools ];
  pname = "hermes-agent-plugins-hermes-security";
  # Hermes reads the dashboard folder only from its plugins folder, so lay it out
  # the same way.
  postInstall = ''
    mkdir -p $out/share/hermes-agent/plugins/hermes-security
    ln -s $out/${python3.sitePackages}/hermes_agent_plugins_hermes_security/dashboard \
      $out/share/hermes-agent/plugins/hermes-security/dashboard
  '';
  # Hermes checks the minimum version of plugins installed as folders. Remove it,
  # so the plugin loads either way.
  postPatch = ''
    rm -rf tests
    sed -i '/requires_hermes/d' plugin.yaml
    mkdir hermes_agent_plugins_hermes_security
    find . -mindepth 1 -maxdepth 1 ! -name hermes_agent_plugins_hermes_security -exec mv -t hermes_agent_plugins_hermes_security {} +
    cp ${pyproject} pyproject.toml
  '';
  pyproject = true;
  sourceRoot = "source/hermes-security";
  src = fetchFromGitHub version;
}
