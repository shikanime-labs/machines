{ config, pkgs, ... }:

{
  home = {
    # Make krew plugin discoverable for kubectl
    sessionPath = [ "${config.home.homeDirectory}/.local/share/krew/bin" ];

    # Plugins installation location
    sessionVariables.KREW_ROOT = "${config.home.homeDirectory}/.local/share/krew";
  };

  home.packages = with pkgs; [ krew ];
}
