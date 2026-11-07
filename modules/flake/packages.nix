{ self, ... }:

{
  perSystem =
    {
      inputs',
      pkgs,
      lib,
      system,
      ...
    }:
    lib.optionalAttrs (system == "x86_64-linux" || system == "aarch64-linux") {
      packages =
        let
          hermes-agent = pkgs.callPackage ../../pkgs/hermes-agent/default.nix {
            hermes-agent = inputs'.hermes-agent.packages.default;
          };
          hermesPlugins = {
            honcho = pkgs.callPackage ../../pkgs/hermes-plugin-honcho { };
            hermes-security = pkgs.callPackage ../../pkgs/hermes-plugin-hermes-security { };
            advanced-delegation = pkgs.callPackage ../../pkgs/hermes-plugin-advanced-delegation { };
            mcp-serve = pkgs.callPackage ../../pkgs/hermes-plugin-mcp-serve { };
          };
        in
        {
          huggingface-oci-image = pkgs.callPackage ../../pkgs/huggingface-oci-image/default.nix {
            inherit system;
          };
          llama-cpp-oci-image = pkgs.callPackage ../../pkgs/llama-cpp-oci-image/default.nix {
            inherit system;
          };
          inherit hermes-agent;
          hermes-agent-oci-image = pkgs.callPackage ../../pkgs/hermes-agent-oci-image/default.nix {
            inherit pkgs system hermes-agent;
            plugins = hermesPlugins;
          };
        }
        // lib.optionalAttrs (system == "aarch64-linux") (
          let
            mkSdImage = host: self.nixosConfigurations.${host}.config.system.build.sdImage;
            mkToplevel = host: self.nixosConfigurations.${host}.config.system.build.toplevel;
          in
          {
            fushi-sd-image = mkSdImage "fushi";
            minish-sd-image = mkSdImage "minish";
            nemishi-sd-image = mkSdImage "nemishi";
            fushi-toplevel = mkToplevel "fushi";
            minish-toplevel = mkToplevel "minish";
            nemishi-toplevel = mkToplevel "nemishi";
          }
        )
        // lib.optionalAttrs (system == "x86_64-linux") (
          let
            mkToplevel = host: self.nixosConfigurations.${host}.config.system.build.toplevel;
          in
          {
            ashira-toplevel = mkToplevel "ashira";
            kushira-toplevel = mkToplevel "kushira";
            manash-toplevel = mkToplevel "manash";
            nalsha-toplevel = mkToplevel "nalsha";
            nixtar-toplevel = mkToplevel "nixtar";
            sashina-toplevel = mkToplevel "sashina";
          }
        );
    };
}
