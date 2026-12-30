{
  config,
  lib,
  pkgs,
  ...
}:

with lib;

let
  mkSshHeadlessHost = user: {
    SetEnv.TERM = "xterm-256color";
    User = user;
  };
  mkSshWorkstationHost = user: {
    ForwardX11 = true;
    SetEnv.TERM = "xterm-256color";
    User = user;
  };
in
{
  catppuccin = {
    autoEnable = true;
    enable = true;
    flavor = "latte";
  };
  home = {
    packages = with pkgs; [
      cachix
      devenv
      docker-credential-helpers
      pass
      qpdf
      rclone
      wget
      zip
    ];
    sessionPath = [ "${config.home.homeDirectory}/.local/bin" ];
  };
  programs = {
    bat.enable = true;
    btop.enable = true;
    carapace.enable = true;
    command-not-found.enable = true;
    dircolors.enable = true;
    direnv = {
      config.global.load_dotenv = true;
      enable = true;
      mise.enable = true;
      nix-direnv.enable = true;
    };
    docker-cli.enable = true;
    gpg.enable = true;
    jujutsu.settings."merge-tools".mergiraf."merge-tool-edits-conflict-markers" = true;
    mergiraf = {
      enable = true;
      enableGitIntegration = true;
      enableJujutsuIntegration = true;
      # nixpkgs added -fno-strict-aliasing for mergiraf's bundled tree-sitter
      # grammars (c937335, 2026-09-30) after our pinned nixpkgs — carry the
      # flag until the pin moves past it.
      package = pkgs.mergiraf.overrideAttrs (old: {
        env = (old.env or { }) // {
          NIX_CFLAGS_COMPILE = "-fno-strict-aliasing";
        };
      });
    };
    mise.enable = true;
    nushell = {
      enable = true;
      extraConfig = ''
        $env.config.show_banner = false

        source ${pkgs.nu_scripts}/share/nu_scripts/custom-completions/vscode/vscode-completions.nu
      '';
      loadSessionVariables = true;
    };
    pay-respects.enable = true;
    ripgrep.enable = true;
    ssh = {
      enable = true;
      enableDefaultConfig = false;
      settings = {
        "ashira.taila659a.ts.net" = mkSshHeadlessHost "commander";
        "fushi.taila659a.ts.net" = mkSshHeadlessHost "commander";
        "kirvesh.taila659a.ts.net" = mkSshHeadlessHost "commander";
        "krensha.taila659a.ts.net" = mkSshHeadlessHost "commander";
        "kushira.taila659a.ts.net" = mkSshHeadlessHost "commander";
        "manash.taila659a.ts.net" = mkSshHeadlessHost "commander";
        "minish.taila659a.ts.net" = mkSshHeadlessHost "commander";
        "nalsha.taila659a.ts.net" = mkSshHeadlessHost "commander";
        "nemishi.taila659a.ts.net" = mkSshHeadlessHost "commander";
        "nixtar.taila659a.ts.net" = mkSshWorkstationHost "shikanime";
        "sashina.taila659a.ts.net" = mkSshHeadlessHost "commander";
        "thinkcentre-m710t.tailfb4bb2.ts.net" = mkSshWorkstationHost "william-phetsinorath";
        "tulvash.taila659a.ts.net" = mkSshHeadlessHost "commander";
      };
    };
    zoxide.enable = true;
  };
  xdg.enable = true;
}
