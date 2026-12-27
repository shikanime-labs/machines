{ pkgs, ... }:

{
  programs.gh = {
    enable = true;
    extensions = [ pkgs.gh-stack ];
    settings.telemetry = "disabled";
  };
}
