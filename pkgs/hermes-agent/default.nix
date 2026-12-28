{
  applyPatches,
  lib,
  libopus,
  package,
}:

package.override (previous: {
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
})
