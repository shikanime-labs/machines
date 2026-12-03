{
  hermes-agent,
  lib,
  libopus,
  ...
}:

let
  honchoAi = hermes-agent.python.pkgs.callPackage ../honcho-ai { };
in
(hermes-agent.override {
  extraPythonPackages = [ honchoAi ];
}).overrideAttrs
  (
    _finalAttrs: previousAttrs: {
      # $out/share/hermes-agent/plugins is a read-only store symlink; replace the
      # link with a copy of the input package's tree (-L dereferences the source
      # symlink), then point the discord adapter at an absolute libopus path
      # (ldconfig is absent on NixOS).
      postInstall = (previousAttrs.postInstall or "") + ''
        rm $out/share/hermes-agent/plugins
        cp --no-preserve=mode -rL ${hermes-agent}/share/hermes-agent/plugins $out/share/hermes-agent/plugins
        substituteInPlace $out/share/hermes-agent/plugins/platforms/discord/adapter_opus.py \
          --replace-fail 'opus_path = ctypes.util.find_library("opus")' 'opus_path = "${lib.getLib libopus}/lib/libopus.so.0"'
      '';
    }
  )
