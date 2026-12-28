{ config, ... }:

{
  home-manager.users.shikanime.imports = [
    ../../../modules/home/base.nix
    ../../../modules/home/helix.nix
    ../../../modules/home/starship.nix
  ];
  sops.secrets.shikanime-hashed-password = {
    key = "hashed-password";
    neededForUsers = true;
    sopsFile = ../../../secrets/nixtar/shikanime.enc.yaml;
  };
  users.users.shikanime = {
    extraGroups = [ "wheel" ];
    hashedPasswordFile = config.sops.secrets.shikanime-hashed-password.path;
    home = "/home/shikanime";
    isNormalUser = true;
    linger = true;
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPasiF/noQ4zAhAwxOpmAJrFIHdhqjHGVp1mCByFOiRg"
    ];
  };
}
