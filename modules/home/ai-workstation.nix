{
  config,
  lib,
  pkgs,
  ...
}:

with lib;

let
  memoryWiki =
    config.services.hermes-agent.package.python.pkgs.callPackage
      ../../pkgs/hermes-agent-plugins-memory-wiki
      { };
  obsidian =
    config.services.hermes-agent.package.python.pkgs.callPackage
      ../../pkgs/hermes-agent-plugins-obsidian
      { };
  proofFinder =
    config.services.hermes-agent.package.python.pkgs.callPackage
      ../../pkgs/hermes-agent-plugins-proof-finder
      { };
  python = pkgs.python3.withPackages (ps: [
    ps.mpmath
    ps.numpy
    ps.scipy
    ps.sympy
    ps.z3-solver
  ]);
in
{
  imports = [ ./ai.nix ];
  services.hermes-agent = {
    # Programs that proof-finder and the Obsidian skills run.
    extraPackages = [
      pkgs.defuddle
      pkgs.elan
      pkgs.poppler-utils
      pkgs.tectonic
      python
    ]
    ++ optionals pkgs.stdenv.hostPlatform.isLinux [ pkgs.bubblewrap ];
    extraPythonPackages = [
      memoryWiki
      obsidian
      proofFinder
    ];
    # This list replaces the one in ai.nix, because the settings merge does not
    # join lists. Change a shared plugin in both.
    settings = mkAfter {
      plugins.enabled = [
        "advanced-delegation"
        "disk-cleanup"
        "google"
        "hermes-security"
        "honcho"
        "memory-wiki"
        "obsidian"
        "platforms/a2a-platform"
        "proof-finder"
        "rea"
        "security-guidance"
      ];
    };
  };
}
