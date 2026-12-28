{ config, ... }:

{
  catppuccin.starship.enable = false;

  programs.starship = {
    configPath = "${config.xdg.configHome}/starship/starship.toml";
    enable = true;
    settings.directory.truncation_length = 4;
  };
}
