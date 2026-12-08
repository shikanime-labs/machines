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
    let
      isLinux = system == "x86_64-linux" || system == "aarch64-linux";
    in
    lib.optionalAttrs (isLinux || system == "aarch64-darwin") {
      packages =
        let
          hermes-agent = pkgs.callPackage ../../pkgs/hermes-agent {
            hermes-agent = inputs'.hermes-agent.packages.default;
          };
          hermes-plugin-advanced-delegation =
            pkgs.callPackage ../../pkgs/hermes-plugin-advanced-delegation
              { };
          hermes-plugin-hermes-mobile-app-connector =
            pkgs.callPackage ../../pkgs/hermes-plugin-hermes-mobile-app-connector { };
          hermes-plugin-hermes-security = pkgs.callPackage ../../pkgs/hermes-plugin-hermes-security { };
          hermes-plugin-honcho = pkgs.callPackage ../../pkgs/hermes-plugin-honcho { };
          hermes-plugin-lcm = pkgs.callPackage ../../pkgs/hermes-plugin-lcm { };
          hermes-plugin-mcp-serve = pkgs.callPackage ../../pkgs/hermes-plugin-mcp-serve { };
          hermes-plugin-memory-wiki = pkgs.callPackage ../../pkgs/hermes-plugin-memory-wiki { };
          hermes-plugin-ponytail = pkgs.callPackage ../../pkgs/hermes-plugin-ponytail { };
        in
        {
          inherit
            hermes-agent
            hermes-plugin-advanced-delegation
            hermes-plugin-hermes-mobile-app-connector
            hermes-plugin-hermes-security
            hermes-plugin-honcho
            hermes-plugin-lcm
            hermes-plugin-mcp-serve
            hermes-plugin-memory-wiki
            hermes-plugin-ponytail
            ;
        }
        // lib.optionalAttrs isLinux {
          huggingface-oci-image = pkgs.callPackage ../../pkgs/huggingface-oci-image/default.nix {
            inherit system;
          };
          llama-cpp-oci-image = pkgs.callPackage ../../pkgs/llama-cpp-oci-image/default.nix {
            inherit system;
          };
          hermes-agent-oci-image = pkgs.callPackage ../../pkgs/hermes-agent-oci-image/default.nix {
            inherit pkgs system hermes-agent;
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
