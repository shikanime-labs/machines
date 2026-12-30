{ inputs, self, ... }: {
  perSystem =
    {
      inputs',
      lib,
      pkgs,
      system,
      ...
    }:
    lib.optionalAttrs (system == "x86_64-linux" || system == "aarch64-linux") {
      packages = {
        gh-pr-artifact = pkgs.callPackage ../../pkgs/gh-pr-artifact/default.nix { };
        hermes-agent-oci-image = pkgs.callPackage ../../pkgs/hermes-agent-oci-image/default.nix {
          cuaDriver = inputs'.cua.packages.default;
          package = inputs'.hermes-agent.packages.default;
          pkgs = import inputs.nixpkgs {
            inherit system;
            config.allowUnfree = true;
          };
        };
        honcho-mcp-oci-image = pkgs.callPackage ../../pkgs/honcho-mcp-oci-image/default.nix { };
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
          cluster-test = pkgs.testers.runNixOSTest ../../tests/cluster.nix;
          firewall-test = pkgs.testers.runNixOSTest ../../tests/firewall.nix;
          kirvesh-toplevel = mkToplevel "kirvesh";
          krensha-toplevel = mkToplevel "krensha";
          kushira-toplevel = mkToplevel "kushira";
          longhorn-test = pkgs.testers.runNixOSTest ../../tests/longhorn.nix;
          manash-toplevel = mkToplevel "manash";
          nalsha-toplevel = mkToplevel "nalsha";
          nixtar-toplevel = mkToplevel "nixtar";
          sashina-toplevel = mkToplevel "sashina";
          tulvash-toplevel = mkToplevel "tulvash";
        }
      );
    };
}
