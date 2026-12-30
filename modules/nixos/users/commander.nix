{ config, ... }:

{
  home-manager.users.commander.imports = [
    ../../../modules/home/base.nix
    ../../../modules/home/helix.nix
    ../../../modules/home/starship.nix
  ];
  sops.secrets.commander-hashed-password = {
    key = "hashed-password";
    neededForUsers = true;
    sopsFile = ../../../secrets/users/commander/login.enc.yaml;
  };
  users.users.commander = {
    extraGroups = [ "wheel" ];
    hashedPasswordFile = config.sops.secrets.commander-hashed-password.path;
    home = "/home/commander";
    isNormalUser = true;
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPasiF/noQ4zAhAwxOpmAJrFIHdhqjHGVp1mCByFOiRg"
    ];
  };
}
