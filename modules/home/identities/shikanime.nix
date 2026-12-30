{
  config,
  lib,
  osConfig,
  ...
}:

with lib;

{
  programs.git.includes = mkBefore [
    { path = config.lib.file.mkOutOfStoreSymlink osConfig.sops.templates.shikanime-git-config.path; }
  ];
  xdg.configFile = {
    "glab-cli/shikanime/config.yml" = {
      force = true;
      source = config.lib.file.mkOutOfStoreSymlink osConfig.sops.templates.shikanime-glab-config.path;
    };
    "jj/conf.d/10-shikanime.toml".source =
      config.lib.file.mkOutOfStoreSymlink osConfig.sops.templates.shikanime-jj-config.path;
  };
}
