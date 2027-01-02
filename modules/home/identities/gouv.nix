{ config, osConfig, ... }:

{
  programs.git.includes = [
    {
      condition = "gitdir:${config.home.homeDirectory}/Projects/Repos/github.com/cloud-pi-native/";
      path = config.lib.file.mkOutOfStoreSymlink osConfig.sops.templates.gouv-git-config.path;
    }
  ];
  xdg.configFile = {
    "glab-cli/gouv/config.yml" = {
      force = true;
      source = config.lib.file.mkOutOfStoreSymlink osConfig.sops.templates.gouv-glab-config.path;
    };
    "jj/conf.d/20-gouv.toml".source =
      config.lib.file.mkOutOfStoreSymlink osConfig.sops.templates.gouv-jj-config.path;
  };
}
