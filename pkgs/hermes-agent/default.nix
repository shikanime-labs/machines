{
  applyPatches,
  lib,
  libopus,
  package,
}:

(package.override (previous: {
  lib = previous.lib // {
    cleanSourceWith =
      args:
      if baseNameOf args.src == "plugins" then
        applyPatches {
          name = "hermes-agent-plugins";
          postPatch = ''
            substituteInPlace platforms/discord/adapter.py \
              --replace-fail 'asyncio.to_thread(load_opus_codec)' 'asyncio.to_thread(discord.opus.load_opus, "${lib.getLib libopus}/lib/libopus.so.0")'
          '';
          src = previous.lib.cleanSourceWith args;
        }
      else
        previous.lib.cleanSourceWith args;
  };
})).overrideAttrs
  (previousAttrs: {
    postInstall = (previousAttrs.postInstall or "") + ''
      substituteInPlace $out/share/hermes-agent/hermes_cli/_launchers.py \
        --replace-fail 'python = python or resolve_store_python(root) or Path(sys.executable)' \
          'python = python or os.environ.get("HERMES_PYTHON") or resolve_store_python(root) or Path(sys.executable)'
    '';
  })
