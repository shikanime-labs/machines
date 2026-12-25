{
  home-manager.users.shikanime.imports = [
    ../../../modules/home/base.nix
    ../../../modules/home/helix.nix
    ../../../modules/home/starship.nix
  ];

  users.users.shikanime = {
    extraGroups = [ "wheel" ];
    home = "/home/shikanime";
    initialHashedPassword = "$y$j9T$HB1msXB0DEq00J48zRpB20$/3rhVrTzGrv1j/cPvZ0clOM2gEe1TeylUG39wgD0C42";
    isNormalUser = true;
    linger = true;
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPasiF/noQ4zAhAwxOpmAJrFIHdhqjHGVp1mCByFOiRg"
    ];
  };
}
