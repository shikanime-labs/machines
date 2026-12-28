{
  home-manager.users.commander.imports = [
    ../../../modules/home/base.nix
    ../../../modules/home/helix.nix
    ../../../modules/home/starship.nix
  ];
  users.users.commander = {
    extraGroups = [ "wheel" ];
    home = "/home/commander";
    isNormalUser = true;
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPasiF/noQ4zAhAwxOpmAJrFIHdhqjHGVp1mCByFOiRg"
    ];
  };
}
