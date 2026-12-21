{ pkgs, inference-normalize }:

pkgs.dockerTools.buildImage {
  name = "inference-normalize";
  tag = "latest";

  # Envoy Gateway loads plugin.wasm from the last layer, the compat variant of the wasm image spec.
  extraCommands = ''
    cp ${inference-normalize}/plugin.wasm plugin.wasm
  '';

  config.Labels = {
    "org.opencontainers.image.description" =
      "inference-normalize Envoy wasm filter for the inference gateway";
    "org.opencontainers.image.licenses" = "Apache-2.0";
    "org.opencontainers.image.source" = "https://github.com/shikanime-labs/machines";
  };

  meta = {
    description = "Envoy proxy-wasm filter normalizing inference traffic: strips replayed reasoning fields from chat completion requests and maps out-of-credit errors to 402";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
  };
}
