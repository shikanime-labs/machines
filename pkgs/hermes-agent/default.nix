{
  hermes-agent,
  lib,
  libopus,
  pkgs,
  ...
}:

let
  hermesPluginLcm = pkgs.callPackage ../hermes-plugin-lcm { };
  hermesPluginMemoryWiki = pkgs.callPackage ../hermes-plugin-memory-wiki { };
  hermesPluginMobile = pkgs.callPackage ../hermes-plugin-hermes-mobile-app-connector { };
  hermesPluginAdvancedDelegation = pkgs.callPackage ../hermes-plugin-advanced-delegation { };
  hermesPluginHermesSecurity = pkgs.callPackage ../hermes-plugin-hermes-security { };
  hermesPluginHoncho = pkgs.callPackage ../hermes-plugin-honcho { };
  hermesPluginMcpServe = pkgs.callPackage ../hermes-plugin-mcp-serve { };
  hermesPluginPonytail = pkgs.callPackage ../hermes-plugin-ponytail { };
in
hermes-agent.overrideAttrs (
  _finalAttrs: previousAttrs: {
    # $out/share/hermes-agent/plugins is a read-only store symlink; replace the
    # link with the fleet copy from the input package (installed at
    # share/hermes-agent/plugins; -L dereferences the source symlink), add the
    # fleet's directory plugins (plugin discovery scans the bundled root), then
    # point the discord adapter at an absolute libopus path (ldconfig is
    # absent on NixOS).
    postInstall = (previousAttrs.postInstall or "") + ''
      rm $out/share/hermes-agent/plugins
      cp --no-preserve=mode -rL ${hermes-agent}/share/hermes-agent/plugins $out/share/hermes-agent/plugins
      cp --no-preserve=mode -r ${hermesPluginLcm} $out/share/hermes-agent/plugins/hermes-lcm
      cp --no-preserve=mode -r ${hermesPluginMemoryWiki} $out/share/hermes-agent/plugins/memory-wiki
      cp --no-preserve=mode -r ${hermesPluginPonytail} $out/share/hermes-agent/plugins/ponytail
      cp --no-preserve=mode -r ${hermesPluginMobile} $out/share/hermes-agent/plugins/hermes-mobile-app-connector
      cp --no-preserve=mode -r ${hermesPluginAdvancedDelegation} $out/share/hermes-agent/plugins/advanced-delegation
      cp --no-preserve=mode -r ${hermesPluginHermesSecurity} $out/share/hermes-agent/plugins/hermes-security
      cp --no-preserve=mode -r ${hermesPluginHoncho} $out/share/hermes-agent/plugins/honcho
      cp --no-preserve=mode -r ${hermesPluginMcpServe} $out/share/hermes-agent/plugins/mcp-serve
      # The opus lookup moved from adapter.py to adapter_opus.py between
      # hermes-agent revisions; patch the first file that ships it (both
      # exist at a6d0aa4b, and only adapter_opus.py carries the lookup).
      for adapter in adapter_opus.py adapter.py; do
        adapterPath=$out/share/hermes-agent/plugins/platforms/discord/$adapter
        if [ -f "$adapterPath" ]; then
          substituteInPlace "$adapterPath" \
            --replace-fail 'opus_path = ctypes.util.find_library("opus")' 'opus_path = "${lib.getLib libopus}/lib/libopus.so.0"' && break
        fi
      done
    '';
  }
)
