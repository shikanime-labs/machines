{ inputs, self, ... }: {
  perSystem =
    {
      inputs',
      pkgs,
      lib,
      system,
      ...
    }:
    {
      packages = {
        # Upstream's flake leaves the version at 0.0.0, and Hermes then refuses
        # every plugin that asks for a minimum version.
        hermes-agent = inputs'.hermes-agent.packages.default.override {
          inherit ((lib.importTOML "${inputs.hermes-agent}/pyproject.toml").project) version;
        };
      }
      // lib.optionalAttrs (system == "x86_64-linux" || system == "aarch64-linux") {
        hermes-agent-oci-image = pkgs.callPackage ../../pkgs/hermes-agent-oci-image/default.nix {
          cuaDriver = inputs'.cua.packages.default;
          package = self.packages.${system}.hermes-agent;
        };
        huggingface-oci-image = pkgs.callPackage ../../pkgs/huggingface-oci-image/default.nix { };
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
