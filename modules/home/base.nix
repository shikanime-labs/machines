{
  colemak.enable = true;

  home = {
    # DO_NOT_TRACK would cover these, but it also stops Claude Code from
    # connecting to Remote Control by itself.
    sessionVariables = {
      ALCHEMY_TELEMETRY_DISABLED = "1";
      CUA_DRIVER_RS_TELEMETRY_ENABLED = "0";
      DISABLE_ERROR_REPORTING = "1"; # Claude Code
      GH_TELEMETRY = "false";
    };

    # This value determines the Home Manager release that your
    # configuration is compatible with. This helps avoid breakage
    # when a new Home Manager release introduces backwards
    # incompatible changes
    #
    # You can update Home Manager without changing this value. See
    # the Home Manager release notes for a list of state version
    # changes in each release
    stateVersion = "26.05";
  };

  programs = {
    bash.enable = true;

    # Let Home Manager install and manage itself
    home-manager.enable = true;
  };
}
