{
  extraDependencyGroups ? [ ],
  extraPythonPackages ? [ ],
  hermes-agent,
  lib,
  libopus,
  stdenv,
  ...
}:

let
  honchoAi = hermes-agent.python.pkgs.callPackage ../honcho-ai { };
  # Darwin ships libopus.0.dylib; Linux ships the libopus.so.0 soname. The
  # pinned adapter falls back to Homebrew paths only when the probed path is
  # empty, so a wrong filename disables voice playback instead of falling
  # back.
  opusLibFile = if stdenv.hostPlatform.isDarwin then "libopus.0.dylib" else "libopus.so.0";
  package = hermes-agent.override {
    inherit extraDependencyGroups;
    extraPythonPackages = [ honchoAi ] ++ extraPythonPackages;
  };
in
package.overrideAttrs (
  _finalAttrs: previousAttrs: {
    # $out/share/hermes-agent/plugins is a read-only store symlink; replace the
    # link with a copy of the input package's tree (-L dereferences the source
    # symlink), then point the discord adapter at an absolute libopus path
    # (ldconfig is absent on NixOS).
    postInstall = (previousAttrs.postInstall or "") + ''
      rm $out/share/hermes-agent/plugins
      cp --no-preserve=mode -rL ${hermes-agent}/share/hermes-agent/plugins $out/share/hermes-agent/plugins
      # The opus lookup moved from adapter.py to adapter_opus.py between
      # hermes-agent revisions; patch whichever file the pinned rev ships.
      for adapter in adapter_opus.py adapter.py; do
        adapterPath=$out/share/hermes-agent/plugins/platforms/discord/$adapter
        if [ -f "$adapterPath" ]; then
          substituteInPlace "$adapterPath" \
            --replace-fail 'opus_path = ctypes.util.find_library("opus")' 'opus_path = "${lib.getLib libopus}/lib/${opusLibFile}"' && break
        fi
      done
    '';
  }
)
