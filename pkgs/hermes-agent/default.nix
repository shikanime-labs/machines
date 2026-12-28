{
  applyPatches,
  fetchFromGitHub,
  lib,
  libopus,
  package,
  writers,
}:

let
  inherit (package) python;
  inherit (python.pkgs) buildPythonPackage setuptools;

  # Run a script in the plugins folder that a Hermes package ships.
  patchPlugins =
    package: postPatch:
    package.override (previous: {
      lib = previous.lib // {
        cleanSourceWith =
          args:
          if baseNameOf args.src == "plugins" then
            applyPatches {
              inherit postPatch;
              name = "hermes-agent-plugins";
              src = previous.lib.cleanSourceWith args;
            }
          else
            previous.lib.cleanSourceWith args;
      };
    });
in
rec {
  hermesAgent = patchPlugins package ''
    substituteInPlace platforms/discord/adapter.py \
      --replace-fail 'asyncio.to_thread(load_opus_codec)' 'asyncio.to_thread(discord.opus.load_opus, "${lib.getLib libopus}/lib/libopus.so.0")'
  '';

  # Turn a Hermes plugin folder into a Python package that Hermes finds through
  # its entry point.
  mkHermesAgentPlugin =
    {
      name,
      postPatch ? "",
      version,
      ...
    }@args:

    let
      module = lib.replaceStrings [ "-" ] [ "_" ] pname;
      pname = "hermes-agent-plugins-${name}";
      pyproject = writers.writeTOML "pyproject.toml" {
        build-system = {
          build-backend = "setuptools.build_meta";
          requires = [ "setuptools" ];
        };
        project = {
          inherit version;
          description = "Hermes Agent plugin ${name}";
          entry-points."hermes_agent.plugins".${name} = module;
          name = pname;
        };
        tool.setuptools = {
          package-data."*" = [ "**/*" ];
          packages = [ module ];
        };
      };
    in
    buildPythonPackage (
      removeAttrs args [ "name" ]
      // {
        inherit pname;
        build-system = [ setuptools ];

        # Hermes reads dashboard pages only from its plugins folder, so lay them out
        # the same way.
        postInstall = ''
          if [ -d $out/${python.sitePackages}/${module}/dashboard ]; then
            mkdir -p $out/share/hermes-agent/plugins/${name}
            ln -s $out/${python.sitePackages}/${module}/dashboard \
              $out/share/hermes-agent/plugins/${name}/dashboard
          fi
        '';

        # Hermes checks the minimum version only for plugins installed as folders.
        # Remove it anyway, so the plugin loads either way.
        postPatch = postPatch + ''
          rm -rf tests
          if [ -e plugin.yaml ]; then
            sed -i -E '/^ *"?requires_hermes"?:/d' plugin.yaml
          fi
          mkdir ${module}
          find . -mindepth 1 -maxdepth 1 ! -name ${module} -exec mv -t ${module} {} +
          cp ${pyproject} pyproject.toml
        '';

        pyproject = true;
      }
    );

  # Build a plugin of NousResearch/hermes-official-plugins, all from one commit.
  mkHermesOfficialPlugin =
    { name, ... }@args:
    mkHermesAgentPlugin (
      {
        sourceRoot = "source/${name}";
        src = fetchFromGitHub (lib.importJSON ./official-plugins.json);
      }
      // args
    );

  # Add plugins to a Hermes package. Hermes reads the dashboard pages of plugins
  # only from its plugins folder, so link them there.
  withPlugins =
    package: plugins:
    (patchPlugins package ''
      for plugin in ${toString plugins}; do
        if [ -d $plugin/share/hermes-agent/plugins ]; then
          ln -s $plugin/share/hermes-agent/plugins/* .
        fi
      done
    '').override
      (previous: {
        extraPythonPackages = (previous.extraPythonPackages or [ ]) ++ plugins;
      });
}
