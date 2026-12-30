{
  perSystem = { lib, pkgs, ... }: {
    checks = lib.optionalAttrs (pkgs.stdenv.hostPlatform.system == "x86_64-linux") {
      cluster = pkgs.testers.runNixOSTest ../../tests/cluster.nix;
      firewall = pkgs.testers.runNixOSTest ../../tests/firewall.nix;
      longhorn = pkgs.testers.runNixOSTest ../../tests/longhorn.nix;
    };
  };
}
