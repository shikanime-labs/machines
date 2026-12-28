{
  home-manager.users.meika = {
    imports = [
      ../../../modules/home/base.nix
      ../../../modules/home/ghostty.nix
      ../../../modules/home/hyprland.nix
      ../../../modules/home/starship.nix
      ../../../modules/home/workstation.nix
    ];
  };

  users.users.meika = {
    extraGroups = [
      "audio"
      "i2c"
      "video"
      "ydotool"
    ];
    home = "/home/meika";
    initialHashedPassword = "$y$j9T$3nIVNUGT/i3/bS3kiaDC7.$KgHv3Ld.O989KuqPTkJlSHq4Uq47eLVES6mL2Vlo324";
    isNormalUser = true;
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPasiF/noQ4zAhAwxOpmAJrFIHdhqjHGVp1mCByFOiRg"
    ];
  };
}
