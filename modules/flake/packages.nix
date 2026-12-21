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
          inference-normalize = pkgs.callPackage ../../pkgs/inference-normalize/default.nix { };
        in
        {
          huggingface-oci-image = pkgs.callPackage ../../pkgs/huggingface-oci-image/default.nix {
            inherit system;
          };
          inherit hermes-agent;
          hermes-agent-oci-image = pkgs.callPackage ../../pkgs/hermes-agent-oci-image/default.nix {
            inherit pkgs system hermes-agent;
          };
          inference-normalize-oci-image =
            pkgs.callPackage ../../pkgs/inference-normalize-oci-image/default.nix
              { inherit pkgs inference-normalize; };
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
            dulva-toplevel = mkToplevel "dulva";
            kushira-toplevel = mkToplevel "kushira";
            manash-toplevel = mkToplevel "manash";
            nalsha-toplevel = mkToplevel "nalsha";
            nixtar-toplevel = mkToplevel "nixtar";
            sashina-toplevel = mkToplevel "sashina";
            silven-toplevel = mkToplevel "silven";
            vorsha-toplevel = mkToplevel "vorsha";
          }
        );
    };
}
