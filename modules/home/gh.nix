{
  config,
  lib,
  osConfig,
  pkgs,
  ...
}:

with lib;

{
  programs.gh = {
    enable = true;
    extensions = [ pkgs.gh-stack ];
  };

  xdg.configFile."gh/hosts.yml" = mkIf (
    pkgs.stdenv.hostPlatform.isLinux
    && (osConfig.sops.templates.github-hosts.owner or null) == config.home.username
  ) { source = config.lib.file.mkOutOfStoreSymlink osConfig.sops.templates.github-hosts.path; };
}
