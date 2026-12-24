{ inputs, self, ... }:

{
  perSystem =
    {
      inputs',
      pkgs,
      lib,
      self',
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
        in
        {
          inherit hermes-agent;
          hermes-plugin-advanced-delegation =
            pkgs.callPackage ../../pkgs/hermes-plugin-advanced-delegation
              { };
          hermes-plugin-hermes-mobile-app-connector =
            pkgs.callPackage ../../pkgs/hermes-plugin-hermes-mobile-app-connector
              { };
          hermes-plugin-hermes-security = pkgs.callPackage ../../pkgs/hermes-plugin-hermes-security { };
          hermes-plugin-honcho = pkgs.callPackage ../../pkgs/hermes-plugin-honcho { };
          hermes-plugin-lcm = pkgs.callPackage ../../pkgs/hermes-plugin-lcm { };
          hermes-plugin-mcp-serve = pkgs.callPackage ../../pkgs/hermes-plugin-mcp-serve { };
          hermes-plugin-memory-wiki = pkgs.callPackage ../../pkgs/hermes-plugin-memory-wiki { };
          hermes-plugin-ponytail = pkgs.callPackage ../../pkgs/hermes-plugin-ponytail { };
        }
        // lib.optionalAttrs isLinux {
          hermes-agent-oci-image = pkgs.callPackage ../../pkgs/hermes-agent-oci-image/default.nix {
            inherit pkgs system;
            hermes-agent = hermes-agent.override {
              extraDependencyGroups = [
                "computer-use"
                "piper"
              ];
            };
            plugins = [
              self'.packages.hermes-plugin-hermes-mobile-app-connector
              self'.packages.hermes-plugin-honcho
              self'.packages.hermes-plugin-lcm
              self'.packages.hermes-plugin-memory-wiki
              self'.packages.hermes-plugin-ponytail
            ];
            skills = "${inputs.skills}/skills";
          };
          huggingface-oci-image = pkgs.callPackage ../../pkgs/huggingface-oci-image/default.nix {
            inherit system;
          };
        }
        // lib.optionalAttrs (system == "aarch64-linux") (
          let
            mkSdImage = host: self.nixosConfigurations.${host}.config.system.build.sdImage;
            mkToplevel = host: self.nixosConfigurations.${host}.config.system.build.toplevel;
          in
          {
            fushi-sd-image = mkSdImage "fushi";
            fushi-toplevel = mkToplevel "fushi";
            minish-sd-image = mkSdImage "minish";
            minish-toplevel = mkToplevel "minish";
            nemishi-sd-image = mkSdImage "nemishi";
            nemishi-toplevel = mkToplevel "nemishi";
          }
        )
        // lib.optionalAttrs (system == "x86_64-linux") (
          let
            mkToplevel = host: self.nixosConfigurations.${host}.config.system.build.toplevel;
          in
          {
            ashira-toplevel = mkToplevel "ashira";
            kirvesh-toplevel = mkToplevel "kirvesh";
            krensha-toplevel = mkToplevel "krensha";
            kushira-toplevel = mkToplevel "kushira";
            manash-toplevel = mkToplevel "manash";
            nalsha-toplevel = mkToplevel "nalsha";
            nixtar-toplevel = mkToplevel "nixtar";
            sashina-toplevel = mkToplevel "sashina";
            tulvash-toplevel = mkToplevel "tulvash";
          }
        );
    };
}
