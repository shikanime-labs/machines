{ config, ... }:

{
  home-manager.users.meika = {
    imports = [
      ../../../modules/home/base.nix
      ../../../modules/home/graphical.nix
      ../../../modules/home/ghostty.nix
      ../../../modules/home/starship.nix
      ../../../modules/home/workstation.nix
    ];
  };
  sops.secrets.meika-hashed-password = {
    key = "hashed-password";
    neededForUsers = true;
    sopsFile = ../../../secrets/users/meika/login.enc.yaml;
  };
  users.users.meika = {
    extraGroups = [
      "audio"
      "video"
    ];
    hashedPasswordFile = config.sops.secrets.meika-hashed-password.path;
    home = "/home/meika";
    isNormalUser = true;
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPasiF/noQ4zAhAwxOpmAJrFIHdhqjHGVp1mCByFOiRg"
    ];
  };
}
