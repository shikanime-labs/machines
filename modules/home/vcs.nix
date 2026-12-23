{ config, pkgs, ... }:

{
  imports = [ ./gh.nix ];

  home.packages = [ pkgs.git-credential-manager ];

  programs = {
    delta.enable = true;

    git = {
      enable = true;
      ignores = [
        ".hermes/"
        ".worktrees/"
      ];
      lfs.enable = true;
      settings = {
        core.excludesFile = "${config.home.homeDirectory}/.config/git/ignore";
        credential.helper = "manager";
      };
    };

    jujutsu = {
      enable = true;
      settings = {
        aliases = {
          fetch = [
            "git"
            "fetch"
            "--all-remotes"
          ];
          prune = [
            "abandon"
            "empty() & mutable()"
            "conflicts()"
          ];
          push = [
            "git"
            "push"
          ];
          restack = [
            "rebase"
            "--onto"
            "trunk()"
            "--source"
            "branch_heads()"
            "--simplify-parents"
          ];
          stack = [
            "rebase"
            "--after"
            "trunk()"
            "--before"
            "closest_merge(@)"
          ];
          stage = [
            "stack"
            "-r"
            "closest_merge(@)+:: ~ empty()"
          ];
          switch = [
            "workspace"
            "add"
          ];
        };
        git.private-commits = "description(substring:\"[private]\")";
        remotes.upstream.auto-track-bookmarks = "main";
        revset-aliases = {
          # Merge commits closest to `to` that are ancestors of @.
          # Mutable branch heads off trunk, excluding tagged releases.
          "branch_heads()" = "roots(trunk()..) & mutable() & ~tags()";
          "closest_merge(to)" = "heads(::to & merges())";
          # Mutable commits stacked within 2 hops of the mutable trunk frontier.
          "stacked()" = "ancestors(reachable(trunk(), mutable()), 2) & mutable()";
        };
        templates.commit_trailers = ''
          format_signed_off_by_trailer(self)
          ++ if(!trailers.contains_key("Change-Id"), format_gerrit_change_id_trailer(self))
        '';
        ui = {
          default-command = "log";
          movement.edit = true;
        };
      };
    };
  };
}
