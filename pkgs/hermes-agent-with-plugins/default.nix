{
  applyPatches,
  package,
  plugins,
}:

# Add plugins built with build-hermes-agent-plugin to a Hermes package.
package.override (previous: {
  extraPythonPackages = (previous.extraPythonPackages or [ ]) ++ plugins;
  lib = previous.lib // {
    cleanSourceWith =
      args:
      if baseNameOf args.src == "plugins" then
        applyPatches {
          name = "hermes-agent-plugins";
          # Hermes reads the dashboard pages of plugins only from this folder.
          postPatch = ''
            for plugin in ${toString plugins}; do
              if [ -d $plugin/share/hermes-agent/plugins ]; then
                ln -s $plugin/share/hermes-agent/plugins/* .
              fi
            done
          '';
          src = previous.lib.cleanSourceWith args;
        }
      else
        previous.lib.cleanSourceWith args;
  };
})
