{ config, osConfig, ... }:

{
  programs.git.includes = [
    { path = config.lib.file.mkOutOfStoreSymlink osConfig.sops.templates.automata-git-config.path; }
  ];
  xdg.configFile."jj/conf.d/20-automata.toml".source =
    config.lib.file.mkOutOfStoreSymlink osConfig.sops.templates.automata-jj-config.path;
}
